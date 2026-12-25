extends Control


















signal command(line: String)
signal closed
signal back_requested
signal tokens_requested
signal wardrobe_requested

const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Body: = preload("res://character.gd")
const Boss: = preload("res://boss_arena_ui.gd")
const SkinFx: = preload("res://weapon_skin_fx.gd")
const FX: = preload("res://fx.gd")
const SIZE: = Vector2(720, 510)
const EDGE: = 16.0
const FOOT_H: = 56.0
const FOOT_Y: = SIZE.y - 8 - FOOT_H
const TAB_Y: = 38.0
const TAB_H: = 26.0
const TAB_GAP: = 6.0
const TAB_COLS: = 5
const TAB_FONT: = "p12"
const BODY_Y: = 104.0
const BODY_B: = FOOT_Y - 8
const GRID: = Rect2(EDGE, BODY_Y, 416, BODY_B - BODY_Y)
const PANEL_X: = EDGE + 416 + 12
const PANEL_W: = SIZE.x - EDGE - PANEL_X
const VIEW: = Rect2(PANEL_X, BODY_Y, PANEL_W, 196)
const INFO: = Rect2(PANEL_X, BODY_Y + 202, PANEL_W, BODY_B - BODY_Y - 202)
const CARD_GAP: = 8.0
const BAR_W: = 16.0
const PAD: = 10.0

const ASK_SIZE: = Vector2(420, 226)
const GLIDER_ID: = 60028
const ASK_TEXT: = "You need to own a Glider to equip the wings cosmetic. Buy one from Felipe on the top of the grassy hill on the Bastion first."
const ASK_TICK: = "I want to purchase anyway"
const TOKENS_ID: = 60021

const TOKEN_PILES: = [[61001, 2], [61002, 3], [61003, 4], [61004, 5], [61005, 10], [61006, 15], [61007, 25], [61008, 50], 
	[61009, 100], [61010, 250], [61011, 500], [61012, 1000], [61013, 5000], [61014, 10000]]
const PET_SLOTS: = -2
const FOLLOW_ICON: = "options_icons_37"
const WARDROBE_ICON: = 8044
const PLAYER_BODY: = 900000
const TELE_GFX: = 111
const TELE_ANIM: = "a714"
const WHITE: = Color(1, 1, 1)
const GREEN: = Color8(0, 220, 0)
const GREY: = Color8(150, 142, 128)
const RED_PLATE: = Color(0.42, 0.07, 0.05, 0.85)
const RARITY: = {"Default": Color("c8c0b0"), "Common": Color("c8c0b0"), "Rare": Color("4aa3ff"), "Epic": Color("c06bff"), "Legendary": Color("ff8a2a"), "Perk": Color("3ddc84"), "Pack": Polished.GOLD}

const COMING_SOON: = ["emote"]

const TABS: = [["weapon", "Gear Skins", "skin", false], ["wings", "Wings", "wings", false], ["tele", "Teleports", "teleport look", false], ["hair", "Hair", "hairstyle", true], 
	["hairfx", "Hair FX", "hair effect", true], 
	["eyes", "Eyes", "eye colour", true], ["aura", "Auras", "aura", false], ["emote", "Emotes", "emote", false], ["pet", "Pets", "pet", false], 
	["mount", "Mounts", "mount", false], ["title", "Titles", "title", false], ["move", "Movement", "movement style", false]]

var main
var tabs: Array = TABS
var caption: = "Cosmetics Store"
var back_text: = "< Support"
var loading_text: = "Opening the store..."
var view_rect: = VIEW
var tab_row: = true
var open_on: = 0
var data: = {}
var tab: = 0
var sel: = {}
var confirm: = false
var ask_glider: = 0
var _ask_ticked: = false
var labels: Array = []
var scroll: ScrollContainer
var _scroll_tab: = -1
var grid: Control
var CELL: = Vector2(0, 40)
var _tabs: Array[Button] = []
var _page: Control
var _back: Button
var _view: SubViewport
var _pivot: Node3D
var _holder: Node3D
var _model: Node3D
var _cam: Camera3D
var _dragging: = false
var _spin: = true
var _dressed: = ""
var _head_cam: = false
var _zoom: = 1.0
var _zoom_to: = 1.0
var _zoom_tab: = -1
var _cam_base: = Vector3.ZERO
var _cam_aim: = Vector3.ZERO
var _tele_left: = 0.0
var _tele_tween: Tween
var _title_tag: Label
var _icons: = {}
var _gear_search: LineEdit
var _gear_open: = {}
var _gear_seen: = false


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(self, SIZE, caption, close, FOOT_Y, false)
	visibility_changed.connect(_reset_zoom)
	_back = Button.new()
	_back.position = Vector2(9, 7)
	_back.size = Vector2(84, 23)
	_back.focus_mode = Control.FOCUS_NONE
	_back.text = back_text
	Polished.button(_back)
	_back.add_theme_font_override("font", Win.UiFont.get_font("p12"))
	_back.set_meta("back", true)
	_back.pressed.connect( func():
		close()
		back_requested.emit())
	add_child(_back)
	var tw: = _tab_widths()
	for i in (tabs.size() if tab_row else 0):
		var b: = Button.new()
		b.position = Vector2(EDGE + (i % _tab_cols()) * (tw[0][i] + tw[1]), TAB_Y + (i / _tab_cols()) * (TAB_H + 4.0))
		b.clip_text = true
		b.size = Vector2(tw[0][i], TAB_H)
		b.focus_mode = Control.FOCUS_NONE
		b.text = tabs[i][1]
		b.set_meta("tab", i)
		b.pressed.connect( func(): _show_tab(i))
		add_child(b)
		_tabs.append(b)
	_build_preview()
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_page)
	get_viewport().size_changed.connect(_on_screen_resized)




func _tab_widths() -> Array:
	var f: = Win.UiFont.get_font(TAB_FONT)
	var n: = _tab_cols()
	var avail: = SIZE.x - EDGE * 2
	var most: = 0.0
	for t in tabs:
		most = maxf(most, f.get_string_size(String(t[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 8.0)
	var gap: = TAB_GAP if (avail - TAB_GAP * (n - 1)) / maxf(1.0, n) >= most else 4.0
	var w: = (avail - gap * (n - 1)) / maxf(1.0, n)
	var out: Array = []
	for i in tabs.size():
		out.append(w)
	return [out, gap]



func _tab_cols() -> int:
	return maxi(TAB_COLS, ceili(tabs.size() / 2.0))



func _on_screen_resized() -> void :
	if visible:
		place(get_viewport_rect().size)


func is_open() -> bool:
	return visible


func close() -> void :
	if visible:
		visible = false
		confirm = false
		ask_glider = 0
		if _gear_search != null:
			_gear_search.release_focus()
		closed.emit()



func on_cosmetics(msg: Dictionary) -> void :
	data = msg
	var ps: Dictionary = msg.get("petslots", {})
	if not ps.is_empty():
		var offers: Array = ps.get("offers", [])
		var from: = int(offers[0][1]) if not offers.is_empty() else 0
		(data["items"] as Array).append([PET_SLOTS, "pet", "Additional Pet Slot", "Common", from, "", 0, "Walk with more than one pet.", "petslots", 1, 0, [], from, 0])
	if _fx_buy >= 0 and int(item(_fx_buy)[6] if not item(_fx_buy).is_empty() else 0) == 1:
		var saved = (msg.get("fxcol", {}) as Dictionary).get(str(_fx_buy), [-1, -1])
		var tried: Array = _fx_try.get(_fx_buy, [-1, -1])
		for k in 2:
			if int(tried[k]) != int(saved[k]):
				command.emit("cosmetics fxcol %d %s %d" % [_fx_buy, "ab"[k], int(tried[k])])
		_fx_buy = -1
	for fid in _fx_try.keys():
		if fid != _fx_buy and not item(fid).is_empty() and int(item(fid)[6]) == 1 and not (msg.get("fxcol", {}) as Dictionary).is_empty():
			_fx_try.erase(fid)
	if int(msg.get("open", 0)) == 1:
		_to_front()
		_back.visible = str(msg.get("from", "")) == "support"
		if not visible:
			place(get_viewport_rect().size)
			visible = true
			sel = {}
			_gear_seen = false
			_gear_open = {}
			if _gear_search != null:
				_gear_search.text = ""
			if open_on > 0:
				var r: = item(open_on)
				for i in tabs.size():
					if not r.is_empty() and tabs[i][0] == String(r[1]):
						tab = i
						sel[String(r[1])] = open_on
				open_on = 0
			_free_mouse()
			_free_mouse.call_deferred()
	confirm = false
	ask_glider = 0
	if visible:
		_rebuild()



func place(vp: Vector2) -> void :
	var f: = preload("res://window_fit.gd").fit(SIZE, vp)
	var s: float = f["scale"]
	var room: = (vp.y - 48.0) / SIZE.y
	if s > room:
		s = room
	s = minf(s, vp.x / SIZE.x)
	scale = Vector2(s, s)

	var pos: = Vector2((vp.x - SIZE.x * s) * 0.5, clampf((vp.y - SIZE.y * s) * 0.5, 24.0, maxf(24.0, vp.y - SIZE.y * s - 24.0)))
	pos.x = clampf(pos.x, 0.0, maxf(0.0, vp.x - SIZE.x * s))
	pos.y = clampf(pos.y, 0.0, maxf(0.0, vp.y - SIZE.y * s))
	position = pos.round()





func _to_front() -> void :
	var p: = get_parent()
	if p != null:
		p.move_child(self, p.get_child_count() - 1)
		for n in get_tree().get_nodes_in_group("over_windows") if is_inside_tree() else []:
			if n != self and n.get_parent() == p and (n as CanvasItem).visible:
				p.move_child(n, p.get_child_count() - 1)


func _free_mouse() -> void :
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE




func slot_key() -> String:
	return tabs[tab][0]


func items_of(slot: String) -> Array:
	var all: Array = data.get("items", [])
	return all.filter( func(r): return is_pack(r) and slot in pack_slots(r)) + all.filter( func(r): return String(r[1]) == slot)


static func is_pack(r: Array) -> bool:
	return not r.is_empty() and String(r[1]) == "pack"



static func pack_slots(r: Array) -> PackedStringArray:
	return String(r[8]).trim_prefix("pack:").split(",", false) if is_pack(r) else PackedStringArray()



func pack_contents(r: Array) -> Array:
	var slots: = pack_slots(r)
	return (data.get("items", []) as Array).filter( func(x): return String(x[1]) in slots and not String(x[3]) in ["Default", "Perk"] and not String(x[8]).begins_with("skin:"))


func item(id: int) -> Array:
	for r in data.get("items", []):
		if int(r[0]) == id:
			return r
	return []


func tokens() -> int:
	var t: Array = data.get("tokens", [0, 0])
	return int(t[0]) + int(t[1]) if t.size() >= 2 else 0


func worn_id(slot: String) -> int:
	return int((data.get("worn", {}) as Dictionary).get(slot, 0))



func picked(slot: String) -> Array:
	var r: = item(int(sel.get(slot, worn_id(slot))))
	if r.is_empty() or (String(r[1]) != slot and not slot in pack_slots(r)):
		var all: = items_of(slot).filter( func(x): return not is_pack(x))
		return all[0] if not all.is_empty() else []
	return r


static func commas(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out




func _show_tab(i: int) -> void :
	tab = i
	confirm = false
	ask_glider = 0
	if slot_key() == "wings" and _pivot != null:
		_pivot.rotation.y = PI
	_rebuild()



func closed_slots() -> Array:
	return data.get("closed", COMING_SOON)


func _rebuild() -> void :
	_to_front()

	var keep: = scroll.scroll_vertical if scroll != null and is_instance_valid(scroll) and _scroll_tab == tab else 0
	_scroll_tab = tab
	labels.clear()
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	for i in _tabs.size():
		Polished.button(_tabs[i], i == tab)
		_tabs[i].add_theme_font_override("font", Win.UiFont.get_font(TAB_FONT))
		if tabs[i][0] in closed_slots():
			_tabs[i].disabled = true
			_tabs[i].add_theme_color_override("font_disabled_color", GREY)
	scroll = null
	grid = null
	if _gear_search != null and slot_key() != "weapon":
		_gear_search.visible = false
	if data.get("items", []).is_empty():
		_label(_page, loading_text, Rect2(EDGE, BODY_Y, GRID.size.x, 28), Polished.ORANGE)
		return
	_build_grid()
	if scroll != null and keep > 0:
		_keep_scroll(scroll, keep)
	_build_view_buttons()
	_build_info()
	_build_footer()
	_build_fx_colours()
	_dress()
	if ask_glider != 0:
		_build_glider_ask()



func _keep_scroll(box: ScrollContainer, to: int) -> void :
	var bar: = box.get_v_scroll_bar()
	bar.max_value = grid.custom_minimum_size.y
	bar.page = box.size.y
	box.scroll_vertical = to
	box.sort_children.connect( func(): box.scroll_vertical = to, CONNECT_ONE_SHOT)


func _label(parent: Control, text: String, rect: Rect2, colour: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: = Win.label(text, rect, colour, font)
	l.horizontal_alignment = align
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
	Polished.button(b, selected)
	parent.add_child(b)
	if red:
		var fill: = ColorRect.new()
		fill.color = RED_PLATE
		fill.position = Vector2(2, 2)
		fill.size = rect.size - Vector2(4, 4)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(fill)
	return b


func _well(parent: Control, rect: Rect2) -> Panel:
	var p: = Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", Polished.box(false, true))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _icon(parent: Control, tex: Texture2D, rect: Rect2, modulate_by: = Color.WHITE) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = rect.position
	t.size = rect.size
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.modulate = modulate_by
	parent.add_child(t)
	return t


func _item_icon(id: int) -> Texture2D:
	if not _icons.has(id):
		var img: = preload("res://asset_bundle.gd").image("res://assets/ui/items/%d.png" % id)
		_icons[id] = ImageTexture.create_from_image(img) if img != null else null
	return _icons[id]



func _token_icon(n: int) -> Texture2D:
	var id: = TOKENS_ID
	for pile in TOKEN_PILES:
		if n >= int(pile[1]):
			id = int(pile[0])
	return _item_icon(id)



func _build_grid() -> void :
	if slot_key() == "weapon":
		return _build_gear_grid()
	var rows: = items_of(slot_key())
	var long: = rows.size() > 9
	var inner_w: = GRID.size.x - (BAR_W + 4 if long else 0.0)
	var cw: = (inner_w - CARD_GAP * 2) / 3.0
	var ch: = (GRID.size.y - CARD_GAP * 2) / 3.0
	CELL = Vector2(0, ch + CARD_GAP)
	var parent: Control = _page
	var origin: = GRID.position
	if long:
		scroll = ScrollContainer.new()
		scroll.position = GRID.position
		scroll.size = Vector2(inner_w, GRID.size.y)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		_page.add_child(scroll)
		grid = Control.new()
		grid.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.custom_minimum_size = Vector2(inner_w, ceilf(rows.size() / 3.0) * (ch + CARD_GAP) - CARD_GAP)
		scroll.add_child(grid)
		scroll.gui_input.connect(_wheel)
		var bar = preload("res://bank_ui.gd").Bar.new()
		bar.ui = self
		bar.position = Vector2(GRID.end.x - BAR_W, GRID.position.y)
		bar.size = Vector2(BAR_W, GRID.size.y)
		_page.add_child(bar)
		parent = grid
		origin = Vector2.ZERO
	var key: = slot_key()
	var chosen: = int(picked(key)[0]) if not picked(key).is_empty() else -1
	for i in rows.size():
		var r: Array = rows[i]
		var id: = int(r[0])
		var rect: = Rect2(origin + Vector2((i % 3) * (cw + CARD_GAP), (i / 3) * (ch + CARD_GAP)), Vector2(cw, ch))
		var card: = Button.new()
		card.position = rect.position
		card.size = rect.size
		card.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			card.add_theme_stylebox_override(st, Polished.box(id == chosen, true))
		card.set_meta("card", id)
		card.pressed.connect( func(): _pick(id))
		parent.add_child(card)
		var th: = Rect2(5, 5, cw - 10, ch - 50)
		_thumb(card, r, th)
		var strip: = ColorRect.new()
		strip.color = Color(RARITY.get(String(r[3]), GREY), 0.85)
		strip.position = Vector2(th.position.x, th.end.y)
		strip.size = Vector2(th.size.x, 2)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(strip)
		if is_pack(r):
			_ribbon(card, th)
		_label(card, String(r[2]), Rect2(3, ch - 43, cw - 6, 18), Polished.GOLD if id == chosen else Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_CENTER)
		var status: = _status(r)
		var pr: = Rect2(6, ch - 24, cw - 12, 18)
		var sale: = _sale(r)
		if not sale.is_empty():
			_label(card, "-%d%%" % int(sale[1]), Rect2(th.end.x - 46, th.position.y + 2, 42, 16), Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_RIGHT)
		if status.is_empty() and not sale.is_empty():
			_sale_price(card, int(r[4]), int(sale[0]), pr, "p12")
		elif status.is_empty():
			_price(card, int(r[4]), pr, "p12")
		else:
			_label(card, status[0], pr, status[1], "p12", HORIZONTAL_ALIGNMENT_CENTER)



func _ribbon(card: Control, th: Rect2) -> void :
	var w: = Win.UiFont.get_font("b12").get_string_size("Pack", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 10
	var plate: = _well(card, Rect2(th.position + Vector2(2, 2), Vector2(w, 18)))
	var fill: = ColorRect.new()
	fill.color = RED_PLATE
	fill.position = Vector2(2, 2)
	fill.size = Vector2(w - 4, 14)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(fill)
	_label(plate, "Pack", Rect2(0, 0, w, 18), RARITY["Pack"], "b12", HORIZONTAL_ALIGNMENT_CENTER)




const GEAR_HEAD_H: = 40.0
const GEAR_TILE_H: = 88.0
const GEAR_GAP: = 6.0
const GEAR_SEARCH_H: = 24.0
const GEAR_GLOWS: = "glows"
const WEAR_KINDS: = {0: "Headgear", 3: "Weapon", 4: "Armour", 5: "Armour", 7: "Armour", 9: "Armour", 10: "Armour"}




func _gear_groups(rows: Array) -> Array:
	var groups: Array = []
	var by_key: = {}
	var glows: Array = []
	for r in rows:
		var asset: = String(r[8])
		if not asset.begins_with("skin:"):
			glows.append(r)
			continue
		var fam: = asset.trim_prefix("skin:").get_slice(".", 0)
		if not by_key.has(fam):
			var pairs: Array = r[11] if r.size() > 11 else []
			var base: = int(pairs[0][0]) if not pairs.is_empty() else 0
			var words: = fam.replace("_", " ")
			var kind: = ""
			var items_ui = main.get("items_ui") if main != null else null
			if items_ui != null and base > 0 and items_ui.meta.has(base):
				kind = String(WEAR_KINDS.get(int(items_ui.meta[base].get("w", -1)), ""))
			by_key[fam] = {"key": fam, "name": words.substr(0, 1).to_upper() + words.substr(1), "kind": kind, "base": base, "rows": []}
			groups.append(by_key[fam])
		by_key[fam]["rows"].append(r)
	if glows.any( func(r): return String(r[8]) != ""):
		groups.append({"key": GEAR_GLOWS, "name": "Weapon glows", "kind": "Any weapon", "base": 0, "rows": glows})
	return groups


func _gear_group_of(groups: Array, id: int) -> String:
	for g in groups:
		for r in g["rows"]:
			if int(r[0]) == id:
				return String(g["key"])
	return ""



func _gear_search_box() -> LineEdit:
	if _gear_search == null:
		var e: = LineEdit.new()
		e.placeholder_text = "Search skins..."
		e.max_length = 24
		e.clear_button_enabled = true
		e.add_theme_icon_override("clear", Win.sprite("close_buttons_0"))
		e.add_theme_font_override("font", Win.UiFont.get_font("p12"))
		e.add_theme_font_size_override("font_size", 16)
		e.add_theme_color_override("font_color", Polished.ORANGE)
		e.add_theme_color_override("font_placeholder_color", GREY)
		e.add_theme_color_override("caret_color", Polished.ORANGE)
		for st in [["normal", false], ["focus", true]]:
			var sb: StyleBox = Polished.box(st[1], true).duplicate()
			sb.content_margin_left = 6
			sb.content_margin_right = 4
			sb.content_margin_top = 2
			sb.content_margin_bottom = 2
			e.add_theme_stylebox_override(st[0], sb)
		e.set_meta("gear_search", true)
		e.text_changed.connect( func(_t):
			if scroll != null and is_instance_valid(scroll):
				scroll.scroll_vertical = 0
			_rebuild())
		add_child(e)
		_gear_search = e
	_gear_search.position = GRID.position
	_gear_search.size = Vector2(GRID.size.x - BAR_W - 4, GEAR_SEARCH_H)
	_gear_search.visible = true
	_gear_search.size.y = maxf(GEAR_SEARCH_H, _gear_search.get_combined_minimum_size().y)
	return _gear_search




func _build_gear_grid() -> void :
	var rows: = items_of("weapon")
	var groups: = _gear_groups(rows)
	var chosen: = int(picked("weapon")[0]) if not picked("weapon").is_empty() else -1
	if not _gear_seen:
		_gear_seen = true
		var home: = _gear_group_of(groups, chosen)
		if home != "":
			_gear_open[home] = true
	var box: = _gear_search_box()
	var query: = box.text.strip_edges()
	var top: = box.size.y + 6
	var area: = Rect2(GRID.position + Vector2(0, top), GRID.size - Vector2(0, top))
	var inner_w: = area.size.x - BAR_W - 4
	var cw: = floorf((inner_w - GEAR_GAP * 3) / 4.0)
	CELL = Vector2(0, GEAR_HEAD_H)
	scroll = ScrollContainer.new()
	scroll.position = area.position
	scroll.size = Vector2(inner_w, area.size.y)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_page.add_child(scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(grid)
	scroll.gui_input.connect(_wheel)
	var bar = preload("res://bank_ui.gd").Bar.new()
	bar.ui = self
	bar.position = Vector2(area.end.x - BAR_W, area.position.y)
	bar.size = Vector2(BAR_W, area.size.y)
	_page.add_child(bar)
	var y: = 0.0
	var shown: = 0
	for g in groups:
		var key: String = g["key"]
		var tiles: Array = g["rows"]
		if query != "" and not String(g["name"]).containsn(query):
			tiles = tiles.filter( func(r): return String(r[2]).containsn(query))
			if tiles.is_empty():
				continue
		shown += 1
		var open: bool = query != "" or bool(_gear_open.get(key, false))
		_gear_head(g, Rect2(0, y, inner_w, GEAR_HEAD_H), open)
		y += GEAR_HEAD_H + 4
		if not open:
			continue
		for i in tiles.size():
			_gear_tile(tiles[i], Rect2((i % 4) * (cw + GEAR_GAP), y + (i / 4) * (GEAR_TILE_H + GEAR_GAP), cw, GEAR_TILE_H), int(tiles[i][0]) == chosen)
		y += ceilf(tiles.size() / 4.0) * (GEAR_TILE_H + GEAR_GAP) - GEAR_GAP + 6
	grid.custom_minimum_size = Vector2(inner_w, maxf(y - 4, 1.0))
	if shown == 0:
		_label(_page, "No skins match your search.", Rect2(area.position.x + 6, area.position.y + 8, inner_w - 12, 18), Polished.ORANGE)



func _gear_head(g: Dictionary, rect: Rect2, open: bool) -> void :
	var key: String = g["key"]
	var head: = _plate(grid, rect)
	head.set_meta("gear_group", key)
	head.pressed.connect( func():
		_gear_open[key] = not bool(_gear_open.get(key, false))
		_rebuild())
	_well(head, Rect2(4, 4, 44, 32))
	if int(g["base"]) > 0 and _item_icon(int(g["base"])) != null:
		_icon(head, _item_icon(int(g["base"])), Rect2(8, 4, 36, 32))
	else:
		var c: = Color.WHITE
		for r in g["rows"]:
			if String(r[8]) != "":
				c = _asset_colour(String(r[8]), RARITY["Epic"])
				break
		_icon(head, SkinFx._soft(), Rect2(6, 6, 40, 28), c).stretch_mode = TextureRect.STRETCH_SCALE
		_icon(head, SkinFx._soft(), Rect2(18, 14, 16, 12), c.lightened(0.6)).stretch_mode = TextureRect.STRETCH_SCALE
	var shown_name: = _label(head, String(g["name"]), Rect2(56, 4, rect.size.x - 56 - 110, 18), Polished.GOLD if open else Polished.ORANGE, "b12")
	shown_name.clip_text = true
	shown_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_label(head, String(g["kind"]), Rect2(56, 22, rect.size.x - 56 - 110, 14), GREY, "p11")
	var n: = 0
	for r in g["rows"]:
		n += 1 if String(r[8]) != "" else 0
	var unit: = "look" if g["key"] == GEAR_GLOWS else "skin"
	_label(head, "%d %s%s" % [n, unit, "" if n == 1 else "s"], Rect2(rect.size.x - 110, 11, 84, 18), GREY, "p11", HORIZONTAL_ALIGNMENT_RIGHT)
	_label(head, "v" if open else ">", Rect2(rect.size.x - 24, 11, 18, 18), Polished.GOLD if open else Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_CENTER)



func _gear_tile(r: Array, rect: Rect2, chosen: bool) -> void :
	var id: = int(r[0])
	var card: = Button.new()
	card.position = rect.position
	card.size = rect.size
	card.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		card.add_theme_stylebox_override(st, Polished.box(chosen, true))
	card.set_meta("card", id)
	card.pressed.connect( func(): _pick(id))
	grid.add_child(card)
	var th: = Rect2(4, 4, rect.size.x - 8, 40)
	_thumb(card, r, th)
	var strip: = ColorRect.new()
	strip.color = Color(RARITY.get(String(r[3]), GREY), 0.85)
	strip.position = Vector2(th.position.x, th.end.y)
	strip.size = Vector2(th.size.x, 2)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(strip)
	var nm: = _label(card, String(r[2]), Rect2(3, 47, rect.size.x - 6, 16), Polished.GOLD if chosen else Polished.ORANGE, "p11", HORIZONTAL_ALIGNMENT_CENTER)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var status: = _status(r)
	var pr: = Rect2(3, 66, rect.size.x - 6, 18)
	var sale: = _sale(r)
	if not sale.is_empty():
		_label(card, "-%d%%" % int(sale[1]), Rect2(th.end.x - 46, th.position.y + 2, 42, 16), Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_RIGHT)
	if status.is_empty():
		_price(card, int(r[4]), pr, "p12")
	else:
		_label(card, status[0], pr, status[1], "p12", HORIZONTAL_ALIGNMENT_CENTER)



func _status(r: Array) -> Array:
	if String(r[8]) == "petslots":
		var ps: Dictionary = data.get("petslots", {})
		return ["%d of %d used" % [int(ps.get("used", 0)), int(ps.get("have", 1))], WHITE]
	var slot: = String(r[1])
	var owned: = int(r[6]) == 1
	if int(r[0]) == worn_id(slot):
		return ["Owned" if slot == "emote" else "Equipped", Polished.GOLD]
	if owned:
		return ["Owned", GREEN]
	if String(r[3]) == "Perk" or (String(r[5]) != "" and int(r[9]) == 0):
		return ["%s rank" % String(r[5]), RARITY["Perk"]]
	return []



func _sale(r: Array) -> Array:
	if String(data.get("t", "")) != "cosmetics" or r.size() < 14 or int(r[13]) <= 0 or int(r[12]) <= int(r[4]):
		return []
	return [int(r[12]), int(r[13])]



func _sale_on(slot: String) -> Array:
	if String(data.get("t", "")) != "cosmetics":
		return []
	for s in data.get("sales", []):
		var on: Array = s[3]
		if "all" in on or slot in on:
			return s
	return []



static func left_text(secs: int) -> String:
	var m: = maxi(1, secs / 60)
	if m >= 1440:
		return "%dd %dh" % [m / 1440, (m % 1440) / 60]
	if m >= 60:
		return "%dh %dm" % [m / 60, m % 60]
	return "%dm" % m



func _sale_price(parent: Control, n: int, was: int, rect: Rect2, font: String) -> void :
	var f = Win.UiFont.get_font(font)
	var text: = commas(n)
	var old: = commas(was)
	var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var ow: float = f.get_string_size(old, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var iw: = 20.0
	var x0: = rect.position.x + maxf(0.0, (rect.size.x - (iw + 4 + tw + 6 + ow)) / 2.0)
	_icon(parent, _token_icon(n), Rect2(x0, rect.position.y + (rect.size.y - 18) / 2.0, iw, 18))
	_label(parent, text, Rect2(x0 + iw + 4, rect.position.y, tw + 2, rect.size.y), Polished.GOLD, font)
	var ox: = x0 + iw + 4 + tw + 6
	_label(parent, old, Rect2(ox, rect.position.y, minf(ow + 2, rect.end.x - ox), rect.size.y), GREY, font)
	var strike: = ColorRect.new()
	strike.color = GREY
	strike.position = Vector2(ox, rect.position.y + rect.size.y / 2.0)
	strike.size = Vector2(minf(ow, rect.end.x - ox), 1)
	strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(strike)



func _price(parent: Control, n: int, rect: Rect2, font: String) -> void :
	var text: = commas(n)
	var tw: = Win.UiFont.get_font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var iw: = 20.0
	var x0: = rect.position.x + maxf(0.0, (rect.size.x - iw - 4 - tw) / 2.0)
	_icon(parent, _token_icon(n), Rect2(x0, rect.position.y + (rect.size.y - 18) / 2.0, iw, 18))
	_label(parent, text, Rect2(x0 + iw + 4, rect.position.y, minf(tw + 2, rect.end.x - x0 - iw - 4), rect.size.y), WHITE, font)



func _thumb(card: Control, r: Array, th: Rect2) -> void :
	var rarity: Color = RARITY.get(String(r[3]), GREY)
	_icon(card, SkinFx._soft(), th, Color(rarity, 0.22)).stretch_mode = TextureRect.STRETCH_SCALE
	var asset: = String(r[8])
	var icon: = int(r[10]) if r.size() > 10 else 0
	if icon > 0 and _item_icon(icon) != null:
		_icon(card, _item_icon(icon), Rect2(th.position + Vector2((th.size.x - 40) / 2.0, (th.size.y - 36) / 2.0), Vector2(40, 36)))
	elif asset.begins_with("emote:"):
		_icon(card, Win.sprite("emote_%d" % int(asset.get_slice(":", 1))), Rect2(th.position + Vector2((th.size.x - 32) / 2.0, (th.size.y - 32) / 2.0), Vector2(32, 32)))
	elif asset == "petslots":
		_icon(card, Win.sprite(FOLLOW_ICON), Rect2(th.position + Vector2((th.size.x - 32) / 2.0, (th.size.y - 32) / 2.0), Vector2(32, 32)))
	elif is_pack(r) and pack_slots(r).size() == 1 and pack_slots(r)[0] == "title":
		_label(card, "Every title", Rect2(th.position.x + 2, th.position.y + (th.size.y - 18) / 2.0, th.size.x - 4, 18), rarity, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	elif String(r[1]) == "title" and _title_fx(card, asset.trim_prefix("title:"), th):
		pass
	elif String(r[1]) == "title":
		var words: = asset.trim_prefix("title:") if asset != "" else "No title"
		_label(card, words, Rect2(th.position.x + 2, th.position.y + (th.size.y - 18) / 2.0, th.size.x - 4, 18), rarity if asset != "" else GREY, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	elif is_pack(r):
		_pack_thumb(card, r, th)
	elif asset.begins_with("eyes:"):
		_eye_thumb(card, asset, th)
	elif _hair_thumb(card, asset, th):
		pass
	elif _pet_thumb(card, asset, th):
		pass
	elif asset == "":
		_label(card, "Default" if String(r[3]) == "Default" and String(r[1]) in ["weapon", "tele", "hair", "eyes"] else "None", Rect2(th.position.x + 2, th.position.y + (th.size.y - 16) / 2.0, th.size.x - 4, 16), GREY, "p12", HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var c: = _asset_colour(asset, rarity)
		_icon(card, SkinFx._soft(), Rect2(th.position + Vector2((th.size.x - 44) / 2.0, (th.size.y - 44) / 2.0), Vector2(44, 44)), c).stretch_mode = TextureRect.STRETCH_SCALE
		_icon(card, SkinFx._soft(), Rect2(th.position + Vector2((th.size.x - 16) / 2.0, (th.size.y - 16) / 2.0), Vector2(16, 16)), c.lightened(0.6)).stretch_mode = TextureRect.STRETCH_SCALE



func _title_fx(card: Control, words: String, th: Rect2) -> bool:
	var RankFx: = preload("res://rank_fx.gd")
	if words == "" or RankFx.title_rank(words) != RankFx.STORE:
		return false
	var fx: Texture2D = RankFx.piece(null, null, words, RankFx.STORE, "", 0, false, "b12", true)
	if fx == null or fx.get_width() - RankFx.PAD * 2 > th.size.x - 4:
		return false
	var tr: = TextureRect.new()
	tr.texture = fx
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.material = RankFx.material()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.size = Vector2(fx.get_width(), fx.get_height() / 2)
	tr.position = th.position + Vector2(roundf((th.size.x - tr.size.x) / 2.0), roundf((th.size.y - tr.size.y) / 2.0))
	tr.set_meta("title_fx", words)
	card.add_child(tr)
	return true

func _pack_thumb(card: Control, r: Array, th: Rect2) -> void :
	var looks: = pack_contents(r)
	var pick: Array = []
	for slot in pack_slots(r):
		for x in looks:
			if String(x[1]) == slot:
				pick.append(x)
				break
	for x in looks:
		if pick.size() >= 3:
			break
		if not x in pick:
			pick.append(x)
	var n: = maxi(1, pick.size())
	var cw: = th.size.x / n
	for i in pick.size():
		var x: Array = pick[i]
		var cell: = Rect2(th.position + Vector2(i * cw + 1, 2), Vector2(cw - 2, th.size.y - 4))
		if String(x[8]).begins_with("eyes:"):
			_eye_thumb(card, String(x[8]), cell)
		else:
			_hair_thumb(card, String(x[8]), cell)



func _eye_thumb(card: Control, asset: String, th: Rect2, tint: = Color.WHITE) -> void :
	var tex: Texture2D = preload("res://cosmetics_fx.gd").eye_icon(asset)
	var k: = maxf(1.0, floorf(minf(th.size.x / tex.get_width(), th.size.y / tex.get_height())))
	var s: = Vector2(tex.get_width(), tex.get_height()) * k
	_icon(card, tex, Rect2(th.position + (th.size - s) / 2.0, s), tint)




func _hair_thumb(card: Control, asset: String, th: Rect2, tint: = Color.WHITE) -> bool:
	var key: String = preload("res://hair_style.gd").key_of(asset)
	if asset.begins_with("hairfx:"):
		key = "fx_" + asset.get_slice(":", 1)
	var tex: Texture2D = preload("res://hair_style.gd").card(key)
	if tex == null:
		return false
	var fit: = minf(th.size.x / tex.get_width(), th.size.y / tex.get_height())
	var s: = Vector2(tex.get_width(), tex.get_height()) * (floorf(fit) if fit >= 1.0 else fit)
	_icon(card, tex, Rect2(th.position + (th.size - s) / 2.0, s), tint)
	return true




func _pet_thumb(card: Control, asset: String, th: Rect2, tint: = Color.WHITE) -> bool:
	var tex: Texture2D = preload("res://cosmetics_fx.gd").pet_card(asset) if asset.begins_with("npc:") or asset.begins_with("mount:") else Auras.card(asset) if asset.begins_with("aura:") else preload("res://tele_fx.gd").card(asset)
	if tex == null:
		return false
	var fit: = minf(th.size.x / tex.get_width(), th.size.y / tex.get_height())
	var s: = Vector2(tex.get_width(), tex.get_height()) * (floorf(fit) if fit >= 1.0 else fit)
	_icon(card, tex, Rect2(th.position + (th.size - s) / 2.0, s), tint)
	return true



func _asset_colour(asset: String, fallback: Color) -> Color:
	if asset.begins_with("hair:"):
		var col: = int(asset.get_slice(":", 2)) if asset.get_slice_count(":") > 2 else -1
		return Body.palette_colour(0, col) if col >= 0 else fallback
	var hex: = asset.get_slice(":", 1).get_slice(",", 0)
	if not asset.begins_with("gfx:") and not asset.begins_with("emote:") and hex.is_valid_html_color():
		return Color.html("#" + hex)
	return fallback


func _pick(id) -> void :
	sel[slot_key()] = id
	_reset_zoom()
	confirm = false
	ask_glider = 0
	_tele_left = 0.0
	var r: = item(id)
	if not r.is_empty() and String(r[1]) == "emote":
		_play_emote(String(r[8]))
	_rebuild()



func _build_info() -> void :
	var well: = _well(_page, INFO)
	var r: = picked(slot_key())
	if r.is_empty():
		return
	var w: = INFO.size.x - PAD * 2
	var chip: = 0.0
	var kind: = String(tabs[tab][2])
	if String(r[8]).begins_with("skin:") and r.size() > 11 and not (r[11] as Array).is_empty() and _item_icon(int(r[11][0][0])) != null:
		chip = 52.0
		var g: Dictionary = _gear_groups([r])[0]
		kind = "%s skin" % String(g["name"])
		_well(well, Rect2(INFO.size.x - PAD - 44, 6, 44, 40))
		_icon(well, _item_icon(int(r[11][0][0])), Rect2(INFO.size.x - PAD - 40, 10, 36, 32))
	_label(well, String(r[2]), Rect2(PAD, 6, w - chip, 18), Polished.GOLD, "b12")
	if String(r[8]) == "petslots":
		return _pet_slots_info(well, r, w)
	var rarity: = "Supporter perk" if String(r[3]) == "Perk" else String(r[3])
	var rw: = Win.UiFont.get_font("p11").get_string_size(rarity, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_label(well, rarity, Rect2(PAD, 24, rw + 1, 14), RARITY.get(String(r[3]), GREY), "p11")
	if is_pack(r):
		var looks: = pack_contents(r)
		kind = "Includes %d items (you own %d)" % [looks.size(), looks.filter( func(x): return int(x[6]) == 1).size()]
	_label(well, kind, Rect2(PAD + rw + 5, 24, w - chip - rw - 5, 14), GREY, "p11")
	var lines: = wrap_words(String(r[7]), w, "p12")
	for i in mini(lines.size(), 2):
		_label(well, lines[i], Rect2(PAD, 40 + i * 15, w, 16), WHITE, "p12")
	var br: = Rect2(PAD, INFO.size.y - 36, w, 30)
	var slot: = String(r[1])
	var id: = int(r[0])
	var owned: = int(r[6]) == 1
	var price: = int(r[4])
	var rank_ok: = int(r[9]) == 1
	var worn: = id == worn_id(slot)
	var line_r: = Rect2(PAD, br.position.y - 20, w, 16)
	if confirm:
		var half: = (w - 8) / 2.0
		_label(well, "Spend %s tokens?" % commas(price), line_r, Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		var yes: = _action(well, Rect2(br.position, Vector2(half, br.size.y)), "Confirm", true)
		yes.set_meta("confirm", true)
		yes.pressed.connect( func():
			_fx_buy = id if fx_kind(String(r[8])) != "" and _fx_try.has(id) else -1
			command.emit("cosmetics buy %d" % id))
		var no: = _action(well, Rect2(br.position + Vector2(half + 8, 0), Vector2(half, br.size.y)), "Cancel", false)
		no.set_meta("cancel", true)
		no.pressed.connect( func():
			confirm = false
			_rebuild())
		return
	var b: Button
	if is_pack(r) and owned:
		b = _action(well, br, "Owned", false, true)
	elif not owned and not rank_ok:
		b = _action(well, br, "Unlocks at %s" % String(r[5]), false, true)
	elif slot == "emote" and owned:
		b = _action(well, br, "Play emote", false)
		b.pressed.connect( func():
			_play_emote(String(r[8]))
			command.emit("emote slot %d" % int(String(r[8]).get_slice(":", 1))))
	elif worn and String(r[3]) == "Default":
		b = _action(well, br, "Equipped", false, true)
	elif worn:
		b = _action(well, br, "Unequip", false)
		b.pressed.connect( func(): command.emit("cosmetics unequip %s" % slot))
	elif owned:
		b = _action(well, br, "Equip", false)
		b.pressed.connect( func(): command.emit("cosmetics equip %d" % id))
	elif tokens() >= price:
		b = _action(well, br, "Buy", true)
		b.pressed.connect( func():
			if needs_glider(r):
				ask_glider = id
				_ask_ticked = false
			else:
				confirm = true
			_rebuild())
	else:
		b = _action(well, br, "Need %s more" % commas(price - tokens()), false, true)
	b.set_meta("action", true)

	if not owned and rank_ok and not _sale(r).is_empty():
		_sale_price(well, price, int(_sale(r)[0]), Rect2(PAD, br.position.y - 21, w, 18), "b12")
	elif not owned and rank_ok:
		_price(well, price, Rect2(PAD, br.position.y - 21, w, 18), "b12")
	elif owned and is_pack(r):
		_label(well, "Every look in it is yours", line_r, GREEN, "p12", HORIZONTAL_ALIGNMENT_CENTER)
	elif owned and not worn and slot != "emote":
		_label(well, "You own this", line_r, GREEN, "p12", HORIZONTAL_ALIGNMENT_CENTER)
	elif worn and slot != "emote":
		_label(well, "Worn now" if String(r[3]) == "Default" else "Worn now. Try others on for free.", line_r, GREY, "p12", HORIZONTAL_ALIGNMENT_CENTER)



func needs_glider(r: Array) -> bool:
	return String(r[1]) == "wings" and String(r[8]).begins_with("skin:") and int(data.get("glider", 1)) == 0




func _build_glider_ask() -> void :
	var r: = item(ask_glider)
	if r.is_empty():
		ask_glider = 0
		return
	var shade: = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_page.add_child(shade)
	var box: = Control.new()
	box.position = ((SIZE - ASK_SIZE) * 0.5).round()
	box.size = ASK_SIZE
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	_page.add_child(box)
	Polished.frame(box, ASK_SIZE, "Glider needed", func(): pass, ASK_SIZE.y - 44, false)
	for c in box.get_children():
		if c is Button:
			box.remove_child(c)
			c.queue_free()
	_well(box, Rect2(18, 44, 80, 72))
	_icon(box, _item_icon(GLIDER_ID), Rect2(22, 48, 72, 64))
	_label(box, "Glider", Rect2(18, 118, 80, 16), Polished.ORANGE, "p11", HORIZONTAL_ALIGNMENT_CENTER)
	var tx: = 112.0
	var tw: = ASK_SIZE.x - tx - 18
	var lines: = wrap_words(ASK_TEXT, tw, "p12")
	for i in mini(lines.size(), 4):
		_label(box, lines[i], Rect2(tx, 42 + i * 15, tw, 16), WHITE, "p12")
	var y: = 42.0 + mini(lines.size(), 4) * 15 + 10
	_well(box, Rect2(tx, y, 44, 40))
	var pic: = _item_icon(int(r[10]))
	if pic != null:
		_icon(box, pic, Rect2(tx + 4, y + 4, 36, 32))
	_label(box, "%s wings" % String(r[2]), Rect2(tx + 52, y + 2, tw - 52, 18), Polished.GOLD, "b12")
	var cost: = commas(int(r[4]))
	var cw: = Win.UiFont.get_font("p12").get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_price(box, int(r[4]), Rect2(tx + 52, y + 20, cw + 26, 18), "p12")
	var ty: = ASK_SIZE.y - 44 - 26
	var tick: = TextureButton.new()
	tick.position = Vector2(tx, ty)
	tick.size = Vector2(16, 16)
	tick.focus_mode = Control.FOCUS_NONE
	tick.texture_normal = Win.sprite("checkbox_2" if _ask_ticked else "checkbox_0")
	box.add_child(tick)
	var words: = Button.new()
	words.flat = true
	words.position = Vector2(tx + 20, ty - 4)
	words.size = Vector2(tw - 20, 24)
	words.focus_mode = Control.FOCUS_NONE
	words.set_meta("ask_tick", true)
	box.add_child(words)
	for b in [tick, words]:
		b.pressed.connect( func():
			_ask_ticked = not _ask_ticked
			_rebuild())
	_label(box, ASK_TICK, Rect2(tx + 20, ty - 4, tw - 20, 24), Polished.ORANGE, "p12")
	var bw: = 120.0
	var bx: = (ASK_SIZE.x - bw * 2 - 12) * 0.5
	var id: = ask_glider
	var buy: = _action(box, Rect2(bx, ASK_SIZE.y - 36, bw, 28), "Buy", true, not _ask_ticked)
	buy.set_meta("ask_buy", true)
	buy.pressed.connect( func():
		if not _ask_ticked:
			return
		ask_glider = 0
		_rebuild()
		command.emit("cosmetics buy %d" % id))
	var cancel: = _action(box, Rect2(bx + bw + 12, ASK_SIZE.y - 36, bw, 28), "Cancel", false)
	cancel.set_meta("ask_cancel", true)
	cancel.pressed.connect( func():
		ask_glider = 0
		_rebuild())



func _pet_slots_info(well: Control, r: Array, w: float) -> void :
	var ps: Dictionary = data.get("petslots", {})
	var have: = int(ps.get("have", 1))
	var most: = int(ps.get("max", 5))
	_label(well, "Pet slots", Rect2(PAD, 24, w, 14), GREY, "p11")
	_label(well, String(r[7]), Rect2(PAD, 40, w, 16), WHITE, "p12")
	_label(well, "You have %d of %d slots." % [have, most], Rect2(PAD, 55, w, 16), WHITE, "p12")
	var br: = Rect2(PAD, INFO.size.y - 36, w, 30)
	if have >= most:
		_action(well, br, "Every slot bought", false, true).set_meta("action", true)
		return
	_label(well, "From %s tokens" % commas(int(r[4])), Rect2(PAD, br.position.y - 20, w, 16), Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
	var b: = _action(well, br, "Buy slots", true)
	b.set_meta("action", true)
	b.pressed.connect( func(): command.emit("cosmetics slots 0"))


func _action(parent: Control, rect: Rect2, text: String, red: bool, off: = false) -> Button:
	var b: = _plate(parent, rect, red and not off)
	b.disabled = off
	_label(b, text, Rect2(Vector2.ZERO, rect.size), GREY if off else (Polished.GOLD if red else Polished.ORANGE), "b12", HORIZONTAL_ALIGNMENT_CENTER)
	return b



static func wrap_words(text: String, width: float, font: String) -> Array:
	var f: = Win.UiFont.get_font(font)
	var out: = []
	var cur: = ""
	for word in text.split(" ", false):
		var t: = word if cur == "" else cur + " " + word
		if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > width and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


func _build_footer() -> void :
	var top: = FOOT_Y + 4
	var h: = SIZE.y - 8 - top
	_icon(_page, _token_icon(tokens()), Rect2(EDGE + 6, top + (h - 24) / 2.0, 26, 24))
	_label(_page, "%s Skull Tokens" % commas(tokens()), Rect2(EDGE + 40, top + 6, 220, 18), WHITE, "b12")
	_label(_page, "Earned in game, or from bonds", Rect2(EDGE + 40, top + 24, 220, 14), GREY, "p11")
	var sale: = _sale_on(String(tabs[tab][0]))
	if sale.is_empty() and String(data.get("t", "")) == "cosmetics" and not data.get("sales", []).is_empty():
		sale = data["sales"][0]
	if sale.is_empty():
		_label(_page, "Try anything on for free.", Rect2(EDGE + 250, top + 6, 196, 16), GREY, "p11")
		_label(_page, "Everything here is looks only.", Rect2(EDGE + 250, top + 24, 196, 16), GREY, "p11")
	else:
		var head: = _label(_page, "%s: %d%% off" % [String(sale[0]), int(sale[1])], Rect2(EDGE + 250, top + 6, 196, 16), Polished.ORANGE, "b12")
		head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		head.clip_text = true
		_label(_page, "Ends in %s. Try on for free." % left_text(int(sale[2])), Rect2(EDGE + 250, top + 24, 196, 16), GREY, "p11")
	var robe: = _plate(_page, Rect2(SIZE.x - EDGE - 112 - 8 - 112, top + (h - 30) / 2.0, 112, 30))
	robe.set_meta("wardrobe", true)
	_icon(robe, _item_icon(WARDROBE_ICON), Rect2(6, 4, 24, 22))
	_label(robe, "Wardrobe", Rect2(32, 0, 74, 30), Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	robe.pressed.connect( func():
		close()
		wardrobe_requested.emit())
	var get_btn: = _plate(_page, Rect2(SIZE.x - EDGE - 112, top + (h - 30) / 2.0, 112, 30), true)
	get_btn.set_meta("get_tokens", true)
	_label(get_btn, "Get tokens", Rect2(0, 0, 112, 30), Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	get_btn.pressed.connect( func():
		close()
		tokens_requested.emit())




func _build_preview() -> void :
	var frame: = Panel.new()
	frame.position = view_rect.position
	frame.size = view_rect.size
	frame.add_theme_stylebox_override("panel", Polished.box(false, true))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var vc: = SubViewportContainer.new()
	vc.position = view_rect.position + Vector2(3, 3)
	vc.size = view_rect.size - Vector2(6, 6)
	vc.stretch = true
	vc.gui_input.connect(_preview_input)
	vc.set_meta("preview", true)
	add_child(vc)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	vc.add_child(_view)
	Boss._stage(_view)
	_cam = _view.get_node("cam")
	_pivot = Node3D.new()
	_view.add_child(_pivot)
	var stand: = MeshInstance3D.new()
	var cyl: = CylinderMesh.new()
	cyl.top_radius = 0.62
	cyl.bottom_radius = 0.66
	cyl.height = 0.12
	stand.mesh = cyl
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = Color("6a5e4c")
	mat.roughness = 1.0
	stand.material_override = mat
	stand.position = Vector3(0, -0.06, 0)
	_pivot.add_child(stand)
	_holder = Node3D.new()
	_pivot.add_child(_holder)
	_title_tag = Win.label("", Rect2(view_rect.position.x + 6, view_rect.position.y + 6, view_rect.size.x - 12, 18), WHITE, "b12")
	add_child(_title_tag)



func _build_view_buttons() -> void :
	var by: = view_rect.end.y - 30
	var left: = _plate(_page, Rect2(view_rect.position.x + 6, by, 26, 24))
	_label(left, "<", Rect2(0, 0, 26, 24), Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	left.pressed.connect( func(): _turn(-0.6))
	var right: = _plate(_page, Rect2(view_rect.end.x - 32, by, 26, 24))
	_label(right, ">", Rect2(0, 0, 26, 24), Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	right.pressed.connect( func(): _turn(0.6))
	var spin: = _plate(_page, Rect2(view_rect.position.x + view_rect.size.x / 2.0 - 34, by, 68, 24))
	spin.set_meta("spin", true)
	_label(spin, "Stop" if _spin else "Spin", Rect2(0, 0, 68, 24), Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
	spin.pressed.connect( func():
		_spin = not _spin
		_rebuild())



func _build_fx_colours() -> void :
	if slot_key() != "hairfx" and slot_key() != "aura":
		return
	var r: = picked(slot_key())
	if r.is_empty() or fx_kind(asset_of(r)) == "":
		return
	var plate: = Rect2(view_rect.position.x + 4, view_rect.end.y - 72, view_rect.size.x - 8, 38)
	var well: = _well(_page, plate)
	_fx_colours(well, Rect2(Vector2(4, 3), plate.size - Vector2(8, 6)), r, int(r[0]), int(r[6]) == 1)


func _turn(by: float) -> void :
	_spin = false
	_pivot.rotation.y += by
	_rebuild()



func try_on() -> Dictionary:
	var ids: Array = []
	var look: Array = []
	if main != null and main.get("items_ui") != null:
		for it in main.items_ui.worn_items:
			ids.append(int(it[0]))
	if main != null and main.get("player") != null:
		look = main.player.look
	var cs: = {}
	var title: = ""
	for t in tabs:
		var r: = picked(t[0])
		if is_pack(r):
			r = item(worn_id(t[0]))
		if r.is_empty():
			continue
		var asset: = String(r[8])
		if t[0] == "wings":
			if asset != "" and r.size() > 11 and not (r[11] as Array).is_empty():
				cs["wings"] = "wings:%d" % int(r[11][0][1])
		elif asset.begins_with("skin:"):
			for pair in (r[11] if r.size() > 11 else []):
				var at: = ids.find(int(pair[0]))
				if at >= 0:
					ids[at] = int(pair[1])
		elif asset.begins_with("title:"):
			title = asset.trim_prefix("title:")
		elif asset != "" and t[0] in ["weapon", "hair", "hairfx", "eyes", "aura", "pet"]:
			cs[t[0]] = fx_coloured(asset, int(r[0]))
	var keep: Array = []
	if slot_key() == "weapon" and not picked("weapon").is_empty():
		for pair in (picked("weapon")[11] if picked("weapon").size() > 11 else []):
			keep.append_array([int(pair[0]), int(pair[1])])
	bare_head(ids, keep)
	var mount: = -1
	if tabs[tab][0] == "mount" and String(picked("mount")[8] if picked("mount").size() > 8 else "").begins_with("mount:"):
		mount = int(String(picked("mount")[8]).get_slice(":", 1))
	var move: = ""
	if tabs[tab][0] == "move" and String(picked("move")[8] if picked("move").size() > 8 else "").begins_with("move:"):
		move = "a" + String(picked("move")[8]).get_slice(":", 2)
	return {"worn": ids, "look": look, "cs": cs, "title": title, "mount": mount, "move": move}





static func bare_head(ids: Array, keep: Array) -> void :
	if not ids.is_empty() and int(ids[0]) > 0 and not keep.has(int(ids[0])):
		ids[0] = 0


func _dress() -> void :
	var t: = try_on()
	var name: = str(main.get("player_name")) if main != null and main.get("player_name") != null else ""
	_tag(t, name)
	var key: = str([t["worn"], t["look"], t["cs"], t.get("mount", -1), t.get("move", "")])
	var head: bool = tabs[tab][3]
	if tab != _zoom_tab:
		_zoom_tab = tab
		_reset_zoom()
	if key == _dressed and head == _head_cam:
		return
	var npcs = main.get("npcs") if main != null else null
	if npcs == null or not npcs.has_method("_make_visual"):
		return
	if key != _dressed or _model == null:
		_dressed = key
		for c in _holder.get_children():
			c.queue_free()
		_model = npcs._make_visual(PLAYER_BODY)
		if _model == null:
			return
		_holder.add_child(_model)
		var n: = {"visual": _model, "id": -1, "node": _holder}
		npcs._dress(n, {"worn": t["worn"], "name": "", "look": t["look"], "cs": t["cs"]})
		if int(t.get("mount", -1)) >= 0 and _model.has_method("set_mount"):
			_model.set_mount(int(t["mount"]))
			_model.play("ready")
		elif String(t.get("move", "")) != "" and _model.has_method("has_anim") and _model.has_anim(String(t["move"])):
			_model.play(String(t["move"]))
		var tag = n.get("tag")
		if tag != null:
			(tag as Node).queue_free()
	_head_cam = head
	_frame_cam()



func _tag(t: Dictionary, name: String) -> void :
	_title_tag.text = ("[%s] %s" % [t["title"], name]) if t["title"] != "" else ""
	_title_tag.size = Vector2(view_rect.size.x - 12, 18)
	_title_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _title_tag.text != "":
		labels.append(_title_tag)






const FX_ROWS: = {"split": ["Left", "Right"], "ombre": ["Roots", "Tips"], "frost": ["Colour"], "storm": ["Colour"], "galaxy": ["Colour"], 
	"spirit": ["Colour"], "inferno": ["Colour"], "aura": ["Colour"]}
const Auras: = preload("res://aura_styles.gd")

const FX_OWN: = {"frost": Color("d8f6ff"), "storm": Color("72d0ff"), "galaxy": Color("8a5aff"), "spirit": Color("5ae0d0"), "inferno": Color("ff8a1f")}
const FX_LABEL_W: = 40.0
var _fx_try: = {}
var _fx_buy: = -1



static func fx_kind(asset: String) -> String:
	if Auras.tintable(asset):
		return "aura"
	var kind: = asset.get_slice(":", 1) if asset.begins_with("hairfx:") else ""
	return kind if FX_ROWS.has(kind) else ""



func fx_picks(id: int) -> Array:
	if _fx_try.has(id):
		return _fx_try[id]
	var c = (data.get("fxcol", {}) as Dictionary).get(str(id), [-1, -1])
	return [int(c[0]), int(c[1])]



func fx_palette(kind: String) -> Array:
	if FX_OWN.has(kind) or kind == "aura":
		return (data.get("fxpals", {}) as Dictionary).get(kind, [])
	return data.get("fxpal", [])




func fx_coloured(asset: String, id: int) -> String:
	var kind: = fx_kind(asset)
	if kind == "":
		return asset
	var pal: = fx_palette(kind)
	var p: = fx_picks(id)
	if kind == "aura":
		return "aura:%s:%s" % [asset.get_slice(":", 1), str(pal[p[0]])] if p[0] >= 0 and p[0] < pal.size() else "aura:" + asset.get_slice(":", 1)
	if FX_OWN.has(kind):
		return "hairfx:%s:%s" % [kind, str(pal[p[0]])] if p[0] >= 0 and p[0] < pal.size() else "hairfx:" + kind
	var own: = asset.get_slice(":", 2).split(",")
	var b: = str(pal[p[1]]) if p[1] >= 0 and p[1] < pal.size() else own[own.size() - 1]
	var a: = str(pal[p[0]]) if p[0] >= 0 and p[0] < pal.size() else ""
	return "hairfx:%s:%s" % [kind, b if a == "" else a + "," + b]




func _fx_colours(parent: Control, rect: Rect2, r: Array, id: int, owned: bool) -> void :
	var kind: = fx_kind(asset_of(r))
	var pal: = fx_palette(kind)
	if kind == "" or pal.is_empty():
		return
	var rows: int = FX_ROWS[kind].size()
	var picks: = fx_picks(id)
	var hair: = Color(0.35, 0.2, 0.09)
	if main != null and main.get("player") != null and (main.player.look as Array).size() >= Body.LOOK_SIZE:
		hair = Body.palette_colour(0, int(main.player.look[8]))
	var own: = asset_of(r).get_slice(":", 2).split(",")
	var defaults: = [hair, Color.html("#" + own[own.size() - 1]) if own[own.size() - 1].is_valid_html_color() else Color.WHITE]
	if FX_OWN.has(kind):
		defaults = [FX_OWN[kind]]
	var aura: = kind == "aura"
	var first: = 1 if aura else 0
	var pitch: = floorf((rect.size.x - FX_LABEL_W) / (pal.size() + 1 - first))
	var side: = minf(pitch - 1.0, (rect.size.y - 2.0) / 2.0 - 1.0)
	if aura:
		side = minf(pitch - 2.0, rect.size.y - 2.0)
	for k in rows:
		var y: = rect.position.y + k * (rect.size.y / 2.0)
		_label(parent, FX_ROWS[kind][k], Rect2(rect.position.x, y + (side - 14.0) / 2.0, FX_LABEL_W - 4, 14), Polished.ORANGE, "p11")
		for i in range(first, pal.size() + 1):
			var s = (GalaxySwatch if aura and str(pal[i - 1]) == Auras.GALAXY else preload("res://makeover_ui.gd").Swatch).new()
			s.colour = defaults[k] if i == 0 else Color.html("#" + str(pal[i - 1]))
			s.chosen = i - 1 == int(picks[k]) or (aura and int(picks[k]) < 0 and str(pal[i - 1]) == Auras.own_tint(asset_of(r)))
			s.position = Vector2(rect.position.x + FX_LABEL_W + (i - first) * pitch, y)
			s.size = Vector2(side, side)
			s.tooltip_text = ("Your hair colour" if k == 0 and rows == 2 else "The effect's own colour") if i == 0 else Auras.tint_name(str(pal[i - 1]))
			s.set_meta("fx_swatch", [k, i - 1])
			s.picked.connect(_fx_pick.bind(id, k, i - 1, owned))
			parent.add_child(s)



class GalaxySwatch extends "res://makeover_ui.gd".Swatch:
	func _draw() -> void :
		super._draw()
		var inner: = Rect2(Vector2(2, 2), size - Vector2(4, 4))
		draw_rect(Rect2(inner.position + inner.size * Vector2(0.5, 0.0), inner.size * Vector2(0.5, 0.5)), Color(0.24, 0.06, 0.42))
		for p in [Vector2(0.25, 0.3), Vector2(0.7, 0.2), Vector2(0.55, 0.7), Vector2(0.2, 0.8)]:
			draw_rect(Rect2((inner.position + inner.size * p).floor(), Vector2(1, 1)), Color(1, 0.95, 1))


func _fx_pick(id: int, k: int, index: int, owned: bool) -> void :
	var p: Array = fx_picks(id).duplicate()
	p[k] = index
	_fx_try[id] = p
	if owned and int(data.get("test", 0)) != 1:
		command.emit("cosmetics fxcol %d %s %d" % [id, "ab"[k], index])
	_rebuild()



func asset_of(r: Array) -> String:
	return String(r[8]) if r.size() > 8 else ""


const HEAD_TOP: = 1.6


func _frame_cam() -> void :
	if _model == null:
		return
	Boss._frame(_model, _cam, _pivot, 3.1)
	if not _head_cam:
		_zoom_base()
		return


	var top: = HEAD_TOP
	var aim: = Vector3(0, top - 0.25, 0)
	_cam.position = aim + Vector3(0, 0.04, 1.05)
	_cam.look_at(aim, Vector3.UP)
	_zoom_base()



const ZOOM_MIN: = 0.5
const ZOOM_MAX: = 1.6
const ZOOM_STEP: = 1.15



func _zoom_base() -> void :
	_cam_base = _cam.position
	var fwd: = - _cam.transform.basis.z
	_cam_aim = _cam_base + fwd * (_cam_base.z / - fwd.z if fwd.z < -0.01 else 3.0)
	_apply_zoom()


func _apply_zoom() -> void :
	if _cam != null and _model != null:
		_cam.position = _cam_aim + (_cam_base - _cam_aim) * _zoom


func _reset_zoom() -> void :
	_zoom = 1.0
	_zoom_to = 1.0
	_apply_zoom()



func _stop_preview() -> void :
	if _tele_tween != null and _tele_tween.is_valid():
		_tele_tween.kill()
	_tele_tween = null
	if _holder != null:
		for c in _holder.get_children():
			if c != _model:
				c.queue_free()


func _play_emote(asset: String) -> void :
	_stop_preview()
	if _model == null or not asset.begins_with("emote:"):
		return
	var slot: = int(asset.get_slice(":", 1))
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://emote_catalog.json"))
	if not raw is Array:
		return
	for e in raw:
		if int(e.get("slot", -1)) == slot:
			var anim: = "a%d" % int(e.get("seq", -1))
			if _model.has_method("has_anim") and _model.has_anim(anim):
				_model.play_once(anim)
			return


func _preview_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_spin = false
	elif event is InputEventMouseMotion and _dragging:
		_pivot.rotation.y += event.relative.x * 0.012
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed:
			var step: = 1.0 / ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else ZOOM_STEP
			_zoom_to = clampf(_zoom_to * step, ZOOM_MIN, ZOOM_MAX)
		accept_event()



func _wheel(ev: InputEvent) -> void :
	if scroll == null or not (ev is InputEventMouseButton) or not ev.pressed:
		return
	if ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		scroll.scroll_vertical += int(CELL.y) * (-1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		scroll.accept_event()


func _process(delta: float) -> void :
	if not visible or _pivot == null:
		return
	if _spin and not _dragging:
		_pivot.rotation.y += delta * 0.5
	if _zoom != _zoom_to:
		_zoom = _zoom_to if absf(_zoom - _zoom_to) < 0.002 else lerpf(_zoom, _zoom_to, minf(1.0, delta * 12.0))
		_apply_zoom()


	if slot_key() == "tele" and _model != null:
		_tele_left -= delta
		if _tele_left <= 0.0:
			var r: = picked("tele")
			var asset: = asset_of(r) if not r.is_empty() else ""
			var anim: = TELE_ANIM
			var gfx: = TELE_GFX
			var start: = 0.0
			var land: = 1.8
			var land_anim: = ""
			var land_gfx: = -1
			var from: = -1.0
			var fx: = -1
			if asset.begins_with("gfx:"):
				gfx = int(asset.get_slice(":", 1))
			elif asset.begins_with("tele:"):
				var p: = asset.trim_prefix("tele:").split(":")
				if p.size() >= 5:
					anim = "a%s" % p[0] if int(p[0]) >= 0 else ""
					gfx = int(p[1])
					start = float(p[2])
					land_anim = "a%s" % p[3] if int(p[3]) >= 0 else ""
					land_gfx = int(p[4])
					land = 0.6 * (int(p[5]) if p.size() > 5 else 3)
					if p.size() > 7:
						from = float(p[6])
						fx = int(p[7])
						if anim != "":
							anim = "%s@%s+%s" % [anim, p[6], snappedf(land - start, 0.01)]
			_tele_left = maxf(3.4, land + 1.8)
			_stop_preview()
			var model: = _model
			var tw: = create_tween()
			_tele_tween = tw
			tw.tween_interval(start)
			tw.tween_callback( func():
				if is_instance_valid(model) and anim != "" and model.has_method("has_anim") and model.has_anim(anim):
					model.play_once(anim)
				if gfx >= 0 and is_instance_valid(_holder):
					FX.gfx_on(_holder, gfx, 0.0, 4.0, maxf(from, 0.0), land - start if from >= 0.0 else 0.0))
			if fx >= 0:
				tw.tween_interval(maxf(land - start - 1.8, 0.0))
				tw.tween_callback( func():
					if is_instance_valid(_holder):
						FX.gfx_on(_holder, fx))
				tw.tween_interval(minf(1.8, land - start))
			else:
				tw.tween_interval(maxf(land - start, 0.0))
			tw.tween_callback( func():
				if is_instance_valid(model) and land_anim != "" and model.has_method("has_anim") and model.has_anim(land_anim):
					model.play_once(land_anim)
				if land_gfx >= 0 and is_instance_valid(_holder):
					FX.gfx_on(_holder, land_gfx))


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if ask_glider != 0:
			ask_glider = 0
			_rebuild()
			get_viewport().set_input_as_handled()
			return
		close()
		get_viewport().set_input_as_handled()

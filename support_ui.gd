extends Control




















signal command(line: String)
signal closed
signal wardrobe_requested

const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Sup: = preload("res://supporter_ranks.gd")
const RankFx: = preload("res://rank_fx.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(680, 516)
const BAR_GAP: = 12.0
const RANK_COL: = 150.0
const TRACK_W: = 130.0
const EDGE: = 16.0
const FOOT_H: = 56.0
const FOOT_Y: = SIZE.y - 8 - FOOT_H
const TAB_Y: = 38.0
const TAB_H: = 26.0
const TAB_GAP: = 8.0
const BODY_Y: = TAB_Y + TAB_H + 10
const BODY_H: = FOOT_Y - 8 - BODY_Y
const LIST: = Rect2(EDGE, BODY_Y, 210, BODY_H)
const PANEL: = Rect2(EDGE + 210 + 12, BODY_Y, SIZE.x - EDGE * 2 - 210 - 12, BODY_H)
const ROW_H: = 28.0
const LADDER_H: = 32.0
const LINK_H: = 34.0
const LEFT_W: = 190.0
const GAP: = 5.0
const WARDROBE_H: = 40.0
const LOOKS_H: = 88.0
const WARDROBE_ICON: = 8044
const ROW_GAP: = 4.0
const FOUNDER_GAP: = 8.0
const PAD: = 10.0
const PANEL_PAD: = 12.0
const WIDE: = SIZE.x - EDGE * 2
const TABS: = ["Ranks", "My perks", "Supporters", "Store"]
const STORE_TAB: = 3
const WALL_TAB: = 2
const CELL: = Vector2(0, ROW_H + ROW_GAP)
const WALL: = Rect2(EDGE, BODY_Y, WIDE - 20, BODY_H)
const WHITE: = Color(1, 1, 1)
const GREEN: = Color8(0, 220, 0)
const GREY: = Color8(150, 142, 128)
const RED_PLATE: = Color(0.42, 0.07, 0.05, 0.85)
const DISCORD_PURPLE: = Color("5865f2")
const DISCORD_SUB: = Color8(222, 224, 252)
const DISCORD_MARK: = "res://assets/menu/discord_mark.png"
const DISCORD_MARK_W: = 24.0
static var _discord_tex = null


static func _discord_mark() -> Texture2D:
	if _discord_tex == null:
		var img: Image = preload("res://asset_bundle.gd").image(DISCORD_MARK)
		_discord_tex = ImageTexture.create_from_image(img) if img != null else false
	return _discord_tex if _discord_tex is Texture2D else null
const CHAT_BG: = Color(0, 0, 0, 0.55)


const SUPPORT_URL: = ""

const BOOST_NOTE: = "Boosting our Discord counts toward your rank: each month of boost adds $5."
const BOOST_SHORT: = "Discord boosts count too: $5 per boost month"

const PATREON_URL: = "https://www.patreon.com/17054289/join"

const PATREON_AUTH: = "https://www.patreon.com/oauth2/authorize?"

const DISCORD_AUTH: = "https://discord.com/oauth2/authorize?"

var main
var data: = {}
var role_titles: Array = []
var worn_title: = ""
var tab: = 0
var picked: = ""
var labels: Array = []
var _tabs: Array[Button] = []
var _page: Control
var _bar: Control
var _note: Label
var wall_rows: Array = []
var store: = {}
var redeem_ask: = []
const REDEEM_ASK: = 10
var buy_ask: = []
var buy_agreed: = false

const CONSENT: = "I want instant delivery and understand there are no cancellations or refunds."
var unlink_armed: = false
var scroll: ScrollContainer
var grid: Control


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(self, SIZE, "Support SkullSlayer", close, FOOT_Y, false)
	get_viewport().size_changed.connect(_on_screen_resized)
	var w: = (WIDE - TAB_GAP * TABS.size()) / (TABS.size() + 1)
	for i in TABS.size():
		var b: = Button.new()
		b.position = Vector2(EDGE + i * (w + TAB_GAP), TAB_Y)
		b.size = Vector2(w, TAB_H)
		b.focus_mode = Control.FOCUS_NONE
		b.text = TABS[i]
		b.pressed.connect( func(): _show_tab(i))
		add_child(b)
		_tabs.append(b)
	var cos: = _plate(self, Rect2(EDGE + TABS.size() * (w + TAB_GAP), TAB_Y, w, TAB_H), true)
	cos.set_meta("cosmetics", true)
	var cos_label: = Win.label("Cosmetics", Rect2(Vector2.ZERO, Vector2(w, TAB_H)), Polished.GOLD, "b12")
	cos.add_child(cos_label)
	cos_label.size = Vector2(w, TAB_H)
	cos.pressed.connect( func():
		command.emit("cosmetics open support")
		close())
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_page)
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_bar)


func is_open() -> bool:
	return visible


func close() -> void :
	if visible:
		visible = false
		closed.emit()



func _on_screen_resized() -> void :
	if visible:
		place(get_viewport_rect().size)



func ask_open() -> void :
	command.emit("support open")



func on_support(msg: Dictionary) -> void :
	data = msg
	unlink_armed = false
	if int(msg.get("open", 0)) == 1 and not visible:
		place(get_viewport_rect().size)
		visible = true
		picked = ""
		_free_mouse()
		_free_mouse.call_deferred()
		tab = WALL_TAB if str(msg.get("tab", "")) == "wall" else (tab if tab != WALL_TAB else 0)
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




func _free_mouse() -> void :
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE




func on_link(msg: Dictionary) -> void :
	var url: = str(msg.get("url", ""))
	if url.begins_with(PATREON_AUTH) or url.begins_with(DISCORD_AUTH):
		open_page.call(url)



func _fit_text(text: String, width: float, font: String) -> String:
	var f: = Win.UiFont.get_font(font)
	var out: = text
	while out.length() > 2 and f.get_string_size(out, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > width:
		out = out.trim_suffix("...").left(-1) + "..."
	return out



func on_bondstore(msg: Dictionary) -> void :
	store = msg
	redeem_ask = []
	if String(msg.get("waiting", "")) != "":
		buy_ask = []
	if visible and tab == STORE_TAB:
		_rebuild()



func on_wall(msg: Dictionary) -> void :
	wall_rows = msg.get("rows", [])
	if visible and tab == WALL_TAB:
		_rebuild()



func on_ach(msg: Dictionary) -> void :
	role_titles = msg.get("role_titles", [])
	worn_title = str(msg.get("title", ""))
	if visible and tab == 1:
		_rebuild()




func ranks() -> Array:
	return data.get("ranks", [])


func total() -> int:
	return int(data.get("total", 0))


func _dollars(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return "$" + s + out



func staff_looks() -> bool:
	return str(data.get("staff", "")) != ""



func my_rank() -> Array:
	var best: Array = []
	for r in ranks():
		if total() >= int(r[3]):
			best = r
	return best


func _next_rank() -> Array:
	for r in ranks():
		if total() < int(r[3]):
			return r
	return []


func _rank(id: String) -> Array:
	for r in ranks():
		if String(r[0]) == id:
			return r
	return []


func _owned_ids() -> Array:
	var out: = []
	for r in ranks():
		if total() >= int(r[3]):
			out.append(String(r[0]))
	return out




func _show_tab(i: int) -> void :
	tab = i
	if i == WALL_TAB:
		command.emit("support wall")
	if i == STORE_TAB:
		command.emit("bondstore open")
	_rebuild()


func _rebuild() -> void :
	labels.clear()
	for holder in [_page, _bar]:
		for c in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
	for i in _tabs.size():
		Polished.button(_tabs[i], i == tab)
	scroll = null
	grid = null
	if tab == 0:
		_build_ranks()
	elif tab == WALL_TAB:
		_build_wall()
	elif tab == STORE_TAB:
		_build_store()
	else:
		_build_perks()
	_build_bar()


func _label(parent: Control, text: String, rect: Rect2, colour: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: = Win.label(text, rect, colour, font)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	l.size = rect.size
	l.set_meta("box_w", rect.size.x)
	labels.append(l)
	return l


func _badge(parent: Control, id: String, at: Vector2, mult: = 1.0) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = Sup.badge(id)
	t.position = at
	t.size = Vector2(13, 11) * mult
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


func _plate(parent: Control, rect: Rect2, red: = false) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	Polished.button(b)
	parent.add_child(b)
	if red:
		var fill: = ColorRect.new()
		fill.color = RED_PLATE
		fill.position = Vector2(2, 2)
		fill.size = rect.size - Vector2(4, 4)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(fill)
	return b




func _discord_dress(b: Button) -> void :
	var fill: = ColorRect.new()
	fill.color = DISCORD_PURPLE
	fill.position = Vector2(2, 2)
	fill.size = b.size - Vector2(4, 4)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(fill)
	var glow: = Panel.new()
	glow.position = Vector2(1, 1)
	glow.size = b.size - Vector2(2, 2)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge: = StyleBoxFlat.new()
	edge.draw_center = false
	edge.border_color = Color(Polished.ORANGE, 0.6)
	edge.border_blend = true
	edge.set_border_width_all(3)
	glow.add_theme_stylebox_override("panel", edge)
	b.add_child(glow)
	if _discord_mark() != null:
		var t: = TextureRect.new()
		t.texture = _discord_mark()
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.position = Vector2(PAD, 5)
		t.size = Vector2(DISCORD_MARK_W, b.size.y - 10)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(t)


func _well(rect: Rect2) -> Panel:
	var p: = Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", Polished.box(false, true))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(p)
	return p



func _build_ranks() -> void :
	if picked == "":
		var next: = _next_rank()
		picked = String(next[0]) if not next.is_empty() else (String(my_rank()[0]) if not my_rank().is_empty() else "founder")
	var order: = ["founder"]
	var rs: = ranks().duplicate()
	rs.reverse()
	for r in rs:
		order.append(String(r[0]))
	for i in order.size():
		var id: String = order[i]
		var row: = _plate(_page, Rect2(LIST.position.x, LIST.position.y + i * (LADDER_H + ROW_GAP) + (FOUNDER_GAP if i > 0 else 0.0), LIST.size.x, LADDER_H), id == picked)
		row.set_meta("rank_row", id)
		row.pressed.connect( func():
			picked = id
			_rebuild())
		_badge(row, id, Vector2(PAD, (LADDER_H - 11) / 2.0))
		var r: = _rank(id)
		_label(row, "Founder" if id == "founder" else String(r[1]), Rect2(PAD + 19, 0, 104, LADDER_H), Sup.colour(id), "b12")
		var right: = LIST.size.x - PAD
		if id == "founder":
			var days: = int(data.get("founder_days", -1))
			_label(row, "ended" if days < 0 else ("today" if days == 0 else ("%d days" % days if days != 1 else "1 day")), Rect2(PAD + 125, 0, right - PAD - 125, LADDER_H), Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			var reached: = total() >= int(r[3]) or staff_looks()
			_label(row, _dollars(int(r[3])), Rect2(PAD + 125, 0, right - PAD - 125 - (20 if reached else 0), LADDER_H), GREEN if reached else Polished.GOLD, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
			if reached:
				var tick: = TextureRect.new()
				tick.texture = Win.sprite("checkbox_2")
				tick.position = Vector2(right - 16, (LADDER_H - 16) / 2.0)
				tick.size = Vector2(16, 16)
				tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(tick)

	var by: = LIST.position.y + order.size() * (LADDER_H + ROW_GAP) - ROW_GAP + FOUNDER_GAP + 6
	var lines: = wrap_text(BOOST_NOTE, LIST.size.x - 8, "p11")
	if lines.size() > 2 or by + lines.size() * 16 > LIST.end.y:
		lines = wrap_text(BOOST_SHORT, LIST.size.x - 8, "p11")
	for j in lines.size():
		_label(_page, lines[j], Rect2(LIST.position.x + 4, by + j * 16, LIST.size.x - 8, 16), Polished.ORANGE, "p11").set_meta("boost", true)
	_build_detail()




func perks_of(id: String) -> Array:
	var out: Array = (Sup.PERKS.get(id, []) as Array).duplicate()
	if id == "founder":
		if int(data.get("founder_tokens", 0)) > 0:
			out.insert(mini(1, out.size()), ["%s Skull Tokens (one-time gift)" % _commas(int(data["founder_tokens"])), true])
		return out
	var r: = _rank(id)
	if r.size() > 4 and int(r[4]) > 0:
		out.insert(mini(1, out.size()), ["%s Skull Tokens (one-time gift)" % _commas(int(r[4])), true])
	return out



static func wrap_text(text: String, width: float, kind: = "p12") -> PackedStringArray:
	var font: = Win.UiFont.get_font(kind)
	var lines: = PackedStringArray()
	var line: = ""
	for word in text.split(" ", false):
		var next: String = word if line == "" else line + " " + word
		if line != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > width:
			lines.append(line)
			line = word
		else:
			line = next
	if line != "":
		lines.append(line)
	return lines




func _perk_rows(parent: Control, perks: Array, box: Rect2, one_space: = false) -> Array:
	var y: = box.position.y
	var n: = 0
	for perk in perks:
		var built: bool = perk[1]
		var lines: = wrap_text(String(perk[0]) + ("" if built else (" " if one_space else "  ") + "(planned)"), box.size.x - 14)
		if y + lines.size() * 20 > box.end.y + 0.5:
			break
		n += 1
		if parent == null:
			y += lines.size() * 20
			continue
		var dot: = ColorRect.new()
		dot.color = WHITE if built else GREY
		dot.position = Vector2(box.position.x + 4, y + 8)
		dot.size = Vector2(4, 4)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.set_meta("perk", String(perk[0]))
		parent.add_child(dot)
		for line in lines:
			_label(parent, line, Rect2(box.position.x + 14, y, box.size.x - 14, 20), WHITE if built else GREY)
			y += 20
	return [n, y]


func _build_detail() -> void :
	var p: = _well(PANEL)
	var x: = PANEL_PAD
	var w: = PANEL.size.x - PANEL_PAD * 2
	var id: = picked
	var r: = _rank(id)
	var founder: = id == "founder"
	_badge(p, id, Vector2(x, PANEL_PAD), 4.0)
	var tx: = x + 52 + 12
	var rname: = "Founder" if founder else String(r[1])
	_label(p, rname, Rect2(tx, PANEL_PAD, w - (tx - x), 22), Sup.colour(id), "b12")
	var y: = PANEL_PAD + 44 + 8
	if founder:
		var have: = bool(data.get("founder", false))
		_label(p, "You are a Founder" if have else "A limited role, not on the ladder", Rect2(tx, PANEL_PAD + 24, w - (tx - x), 20), GREEN if have else Polished.ORANGE)
		if not have:
			_label(p, founder_ends_text(), Rect2(x, y, w, 20), WHITE)
			y += 20 + 10
	else:
		var left: = int(r[3]) - total()
		var how: = "reached" if left <= 0 else ("unlocked for staff" if staff_looks() else "%s to go" % _dollars(left))
		_label(p, "Unlocks at %s: %s" % [_dollars(int(r[3])), how], Rect2(tx, PANEL_PAD + 24, w - (tx - x), 20), GREEN if left <= 0 or staff_looks() else Polished.GOLD)
	_label(p, "Rank rewards", Rect2(x, y, w, 20), Polished.GOLD, "b12")
	y += 22

	var sy: = PANEL.size.y - PANEL_PAD - 26
	var room: = sy - 30 - y
	if founder:
		var by: = sy - 12 - 14 - 30
		room = by - 6 - y
		var join: = _plate(p, Rect2(x, by, w, 30), true)
		join.set_meta("patreon", true)
		join.tooltip_text = "Opens %s in your browser" % PATREON_URL
		_label(join, "Join on Patreon", Rect2(0, 0, w, 30), Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
		join.pressed.connect( func(): open_page.call(PATREON_URL))
		var sub: = "Already a patron? Link Patreon on My perks" if int(data.get("patreon", 0)) == 1 else "Opens patreon.com in your web browser"
		_label(p, sub, Rect2(x, by + 32, w, 14), GREY, "p11", HORIZONTAL_ALIGNMENT_CENTER)
	y = _perk_rows(p, perks_of(id), Rect2(x, y, w, room))[1]
	if not founder:
		var idx: = ranks().find(r)
		_label(p, "Your first supporter rank" if idx <= 0 else "Also includes all %s rewards" % String(ranks()[idx - 1][1]), Rect2(x, y + 6, w, 20), Polished.ORANGE)
	var strip: = ColorRect.new()
	strip.color = CHAT_BG
	strip.position = Vector2(x - 2, sy)
	strip.size = Vector2(w + 4, 26)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(strip)
	_badge(p, id, Vector2(x + 4, sy + 7.5))
	var me: = str(main.player_name) if main != null and "player_name" in main and str(main.player_name) != "" else "You"
	var nc: = 0
	if not founder and ranks().find(r) >= ranks().find(_rank(String(data.get("colour_from", "bonebound")))):
		nc = int(r[2])
	var line: = RichTextLabel.new()
	line.bbcode_enabled = true
	line.scroll_active = false
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.clip_contents = true
	line.position = Vector2(x + 22, sy + 3)
	line.size = Vector2(w - 26, 20)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_override("normal_font", Win.UiFont.get_font("p12"))
	Sup.use_bold(line)
	line.add_theme_font_size_override("normal_font_size", 16)
	line.add_theme_constant_override("shadow_offset_x", 1)
	line.add_theme_constant_override("shadow_offset_y", 1)
	line.add_theme_color_override("font_shadow_color", Color.BLACK)
	line.set_meta("preview", true)
	line.material = RankFx.material()
	p.add_child(line)
	var nf: = RankFx.name_rank(4, 4) if founder else RankFx.name_rank(int(r[2]), nc)
	var tf: = RankFx.title_rank(rname)
	var fx_pad: = RankFx.PAD * 2 if nf > 0 or tf > 0 else 0

	var shown: = me
	var name_bb: = ""
	while true:
		var safe: = shown.replace("[", "[lb]")
		name_bb = Sup.name_bb(safe + ":", nc, false)
		if name_bb == "":
			name_bb = "[color=#ffffff]%s:[/color]" % safe
		line.text = "[color=#ffdf00][lb]%s[rb][/color] %s [color=#ffff00]gz on the kill![/color]" % [rname, name_bb]
		line.set_meta("plain", "[%s] %s: gz on the kill!" % [rname, shown])

		var plain_w: = Win.UiFont.get_font("p12").get_string_size(String(line.get_meta("plain")), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + fx_pad
		if plain_w <= line.size.x - 4 or shown.length() <= 2:
			break
		shown = shown.trim_suffix("...").left(-1) + "..."
	if nf > 0 or tf > 0:
		var fx: = RankFx.piece(null, null, rname, tf, shown if nf > 0 else "", nf, false)
		if fx != null:
			line.clear()
			line.add_image(fx, fx.get_width(), fx.get_height() / 2)
			var rest: = "[color=#ffffff]:[/color]" if nf > 0 else " " + name_bb
			line.append_text("%s [color=#ffff00]gz on the kill![/color]" % rest)



func founder_ends_text() -> String:
	var when : = str(data.get("founder_ends", ""))
	var days: = int(data.get("founder_days", -1))
	if when == "":
		return "A limited role"
	if days < 0:
		return "Founder ended on %s" % when 
	if days == 0:
		return "Founder ends today, %s" % when 
	return "Founder ends %s, %d day%s left" % [ when , days, "" if days == 1 else "s"]



func _build_wall() -> void :
	var well: = _well(WALL)
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll = ScrollContainer.new()
	scroll.position = WALL.position + Vector2(PANEL_PAD, PANEL_PAD)
	scroll.size = WALL.size - Vector2(PANEL_PAD, PANEL_PAD) * 2
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_page.add_child(scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(grid)
	scroll.gui_input.connect(_wheel)
	var bar = preload("res://bank_ui.gd").Bar.new()
	bar.ui = self
	bar.position = Vector2(WALL.end.x + 4, WALL.position.y)
	bar.size = Vector2(16, WALL.size.y)
	_page.add_child(bar)
	var groups: = []
	var rs: = ranks().duplicate()
	rs.reverse()
	for r in rs:
		groups.append([String(r[0]), String(r[1])])
	groups.append(["founder", "Founders"])
	var col_w: = (scroll.size.x - 12) / 2.0
	var y: = 0.0
	var any: = false
	for g in groups:
		var names: = wall_rows.filter( func(row): return String(row[1]) == g[0])
		if names.is_empty():
			continue
		if any:
			y += 8
		any = true
		_badge(grid, g[0], Vector2(0, y + (ROW_H - 11) / 2.0))
		_label(grid, g[1], Rect2(19, y, col_w * 2 - 19, ROW_H), Sup.colour(g[0]), "b12").set_meta("scrolls", true)
		y += CELL.y
		for i in names.size():
			var row: Array = names[i]
			var cx: = PAD + (i % 2) * (col_w + 12)
			var online: = bool(row[2])
			_badge(grid, g[0], Vector2(cx, y + (ROW_H - 11) / 2.0))
			_label(grid, String(row[0]), Rect2(cx + 19, y, col_w - 19 - (56 if online else 4), ROW_H), Sup.colour(g[0])).set_meta("scrolls", true)
			if online:
				_label(grid, "online", Rect2(cx + col_w - 54, y, 50, ROW_H), GREEN, "p11", HORIZONTAL_ALIGNMENT_RIGHT).set_meta("scrolls", true)
			if i % 2 == 1 or i == names.size() - 1:
				y += CELL.y
	if not any:
		_label(grid, "Nobody is on the wall yet.", Rect2(0, 0, scroll.size.x, ROW_H), Polished.ORANGE)
	grid.custom_minimum_size = Vector2(scroll.size.x, y)
	grid.size = Vector2(scroll.size.x, maxf(y, scroll.size.y))



func rank_after(dollars: int) -> Array:
	var best: Array = []
	for r in ranks():
		if total() + dollars >= int(r[3]):
			best = r
	return [] if best.is_empty() or best == my_rank() else best


func _commas(n: int) -> String:
	return _dollars(n).substr(1)



func _build_store() -> void :
	_load_currency()
	var bonds: Array = store.get("bonds", [])
	if bonds.is_empty():
		_label(_page, "Opening the store...", Rect2(EDGE, BODY_Y, WIDE, ROW_H), Polished.ORANGE)
		return
	var dev: = int(store.get("dev", 0)) == 1
	var gap: = 6.0 if bonds.size() >= 5 else 12.0
	var cpad: = 4.0 if bonds.size() >= 5 else PAD
	var cw: = (WIDE - gap * (bonds.size() - 1)) / bonds.size()
	var ch: = 218.0
	for i in bonds.size():
		var b: Array = bonds[i]
		var id: = int(b[0])
		var dollars: = int(b[1])
		var tokens: = int(b[2])
		var full: = str(b[3]) if b.size() > 3 else "Bastion bond"
		var card: = _well(Rect2(EDGE + i * (cw + gap), BODY_Y, cw, ch))
		card.set_meta("bond_card", id)
		var icon: = TextureRect.new()
		icon.texture = _item_icon(id)
		icon.position = Vector2((cw - 72) / 2.0, 8)
		icon.size = Vector2(72, 64)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(icon)

		var tier: = full.get_slice(" ", 0)
		var inner: = cw - cpad * 2
		_label(card, "%s bond" % tier, Rect2(cpad, 78, inner, 20), Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
		_label(card, "%s tokens" % _commas(tokens), Rect2(cpad, 100, inner, 18), WHITE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		var bonus: = roundi(100.0 * tokens / maxf(1.0, dollars * 100.0)) - 100
		_label(card, "+%d%% bonus" % bonus if bonus > 0 else "No bonus", Rect2(cpad, 118, inner, 18), GREEN if bonus > 0 else GREY, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		var reach: = rank_after(dollars)
		if not reach.is_empty():
			var rid: = String(reach[0])
			_label(card, "Reaches", Rect2(cpad, 140, inner, 16), GREY, "p11", HORIZONTAL_ALIGNMENT_CENTER)
			var tw: = Win.UiFont.get_font("b12").get_string_size(String(reach[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var x0: = cpad + maxf(0.0, (inner - 17 - tw) / 2.0)
			_badge(card, rid, Vector2(x0, 156 + 4.5))
			var rl: = _label(card, String(reach[1]), Rect2(x0 + 17, 156, minf(tw + 2, inner - (x0 - cpad) - 17), 20), Sup.colour(rid), "b12")
			rl.set_meta("reach", rid)
		var buy: = _plate(card, Rect2(cpad, ch - cpad - 30, cw - cpad * 2, 30), true)
		buy.set_meta("buy", i + 1)
		var shown: Array = (store.get("prices", {}) as Dictionary).get(currency, [])
		_label(buy, "Buy  %s" % money(currency, int(shown[i]) if i < shown.size() else dollars), Rect2(0, 0, cw - cpad * 2, 30), Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
		var tier_no: = i + 1
		buy.disabled = String(store.get("waiting", "")) != ""
		var price_text: = money(currency, int(shown[i]) if i < shown.size() else dollars)
		buy.pressed.connect( func():
			buy_ask = [tier_no, tier, price_text]
			buy_agreed = false
			redeem_ask = []
			_rebuild())

	var by: = BODY_Y + ch + 8
	var well: = _well(Rect2(EDGE, by, WIDE, BODY_Y + BODY_H - by))
	var held: Array = store.get("tokens", [0, 0])
	var waiting: = []
	var names: = {}
	for b in bonds:
		names[int(b[0])] = str(b[3]).get_slice(" ", 0) if b.size() > 3 else "bond"
	var n_wait: = 0
	for p in store.get("pending", []):
		waiting.append("%d %s" % [int(p[1]), names.get(int(p[0]), "bond")])
		n_wait += int(p[1])
	var pay: = String(store.get("pay", "pretend" if dev else "none"))
	var paying: = String(store.get("waiting", "")) != ""
	var stripe_note: = "Pay by card through Stripe." if int(store.get("live", 0)) == 1 else "Test mode: pay with a Stripe test card."
	var note: = stripe_note if pay == "stripe" else ("Dev: Buy pretends to pay." if pay == "pretend" else "Payments are coming soon.")
	var line: = "Waiting for your payment in the browser..." if paying else (("Waiting: " + ", ".join(waiting)) if n_wait > 0 else note)

	var worth: = {}
	for b in bonds:
		worth[int(b[0])] = int(b[2])
	var n_held: = 0
	var held_tokens: = 0
	for h in store.get("held", []):
		n_held += int(h[1])
		held_tokens += int(h[1]) * int(worth.get(int(h[0]), 0))
	var bh: = 30.0
	var bt: = (well.size.y - bh) / 2.0
	if not buy_ask.is_empty():
		_build_buy_ask(well, bt, bh)
		return
	if not redeem_ask.is_empty():
		var ask_n: = int(redeem_ask[0])
		var ask_t: = int(redeem_ask[1])
		_label(well, "Redeem %d bonds for %s Skull Tokens?" % [ask_n, _commas(ask_t)], Rect2(PAD, 4, WIDE - PAD * 2 - 168, 20), Polished.GOLD, "b12")
		_label(well, "Every bond in your pack is used up.", Rect2(PAD, 24, WIDE - PAD * 2 - 168, 18), WHITE)
		var yes: = _plate(well, Rect2(WIDE - PAD - 160, bt, 76, bh), true)
		yes.set_meta("redeem_yes", true)
		_label(yes, "Yes", Rect2(0, 0, 76, bh), Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
		yes.pressed.connect( func():
			command.emit("bondstore redeemall %d %d" % [ask_n, ask_t])
			redeem_ask = []
			_rebuild())
		var no: = _plate(well, Rect2(WIDE - PAD - 76, bt, 76, bh))
		no.set_meta("redeem_no", true)
		_label(no, "No", Rect2(0, 0, 76, bh), Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_CENTER)
		no.pressed.connect( func():
			redeem_ask = []
			_rebuild())
		return
	var text_w: = WIDE - PAD * 2 - 96 - 8 - 104 - 8 - (104 if paying else 0)
	_label(well, "Skull Tokens: %s in your pack, %s in bank" % [_commas(int(held[0])), _commas(int(held[1]))], Rect2(PAD, 4, WIDE - PAD * 2 - 216, 20), WHITE)
	_label(well, line, Rect2(PAD, 24, text_w, 18), Polished.GOLD if paying else (GREEN if n_wait > 0 else GREY))
	if paying:
		var cancel: = _plate(well, Rect2(WIDE - PAD - 96 - 8 - 104 - 104, bt, 96, bh))
		cancel.set_meta("cancel", true)
		_label(cancel, "Cancel", Rect2(0, 0, 96, bh), Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_CENTER)
		cancel.pressed.connect( func(): command.emit("bondstore cancel"))

	var redeem: = _plate(well, Rect2(WIDE - PAD - 96 - 8 - 104, bt, 104, bh))
	redeem.set_meta("redeem_all", true)
	redeem.disabled = n_held == 0
	redeem.tooltip_text = ("Redeem the %d %s in your pack for %s Skull Tokens" % [n_held, "bond" if n_held == 1 else "bonds", _commas(held_tokens)]) if n_held > 0 else "Collected bonds in your pack can be redeemed here"
	_label(redeem, "Redeem all", Rect2(0, 0, 104, bh), Polished.ORANGE if n_held > 0 else GREY, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	redeem.pressed.connect( func():
		if n_held >= REDEEM_ASK:
			redeem_ask = [n_held, held_tokens]
			_rebuild()
		else:
			command.emit("bondstore redeemall %d %d" % [n_held, held_tokens]))

	var collect: = _plate(well, Rect2(WIDE - PAD - 96, bt, 96, bh))
	collect.set_meta("collect", true)
	collect.disabled = n_wait == 0
	collect.tooltip_text = "" if n_wait > 0 else "Paid bonds wait here until you collect them"
	_label(collect, "Collect", Rect2(0, 0, 96, bh), Polished.ORANGE if n_wait > 0 else GREY, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	collect.pressed.connect( func(): command.emit("bondstore collect"))
	if n_wait > 0:
		var ring: = Panel.new()
		ring.position = Vector2.ZERO
		ring.size = collect.size
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var edge: = StyleBoxFlat.new()
		edge.draw_center = false
		edge.border_color = Polished.GOLD
		edge.set_border_width_all(2)
		ring.add_theme_stylebox_override("panel", edge)
		ring.set_meta("collect_pulse", true)
		collect.add_child(ring)
		var pulse: = ring.create_tween().set_loops()
		pulse.tween_property(ring, "modulate:a", 0.2, 0.7).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(ring, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)




func _build_buy_ask(well: Panel, bt: float, bh: float) -> void :
	var tier_no: = int(buy_ask[0])
	var text_w: = WIDE - PAD * 2 - 96 - 8 - 96 - 12
	_label(well, "Buy the %s bond for %s?" % [String(buy_ask[1]), String(buy_ask[2])], Rect2(PAD, 4, text_w, 20), Polished.GOLD, "b12")
	var tick: = TextureButton.new()
	tick.position = Vector2(PAD, 30)
	tick.size = Vector2(16, 16)
	tick.focus_mode = Control.FOCUS_NONE
	tick.texture_normal = Win.sprite("checkbox_2" if buy_agreed else "checkbox_0")
	tick.texture_hover = Win.sprite("checkbox_5" if buy_agreed else "checkbox_3")
	tick.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tick.set_meta("consent_tick", true)
	tick.pressed.connect( func():
		buy_agreed = not buy_agreed
		_rebuild())
	well.add_child(tick)
	var font: = Win.UiFont.get_font("p12")
	var line_w: = text_w - 22
	var lines: Array = []
	var cur: = ""
	for word in String(store.get("consent", CONSENT)).split(" "):
		var next: = word if cur == "" else cur + " " + word
		if cur != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > line_w:
			lines.append(cur)
			cur = word
		else:
			cur = next
	if cur != "":
		lines.append(cur)
	for k in lines.size():
		_label(well, lines[k], Rect2(PAD + 22, 28 + k * 18, line_w, 18), WHITE).set_meta("consent", true)
	var pay: = _plate(well, Rect2(WIDE - PAD - 96 - 8 - 96, bt, 96, bh), true)
	pay.set_meta("pay", true)
	pay.disabled = not buy_agreed
	pay.tooltip_text = "" if buy_agreed else "Tick the box first"
	_label(pay, "Pay", Rect2(0, 0, 96, bh), Polished.GOLD if buy_agreed else GREY, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	if String(store.get("pay", "")) == "stripe":
		_label(well, "(launches Stripe in your browser)", Rect2(WIDE - PAD - 96 - 8 - 96 + 48 - 100, bt + bh + 4, 200, 16), GREY, "p11", HORIZONTAL_ALIGNMENT_CENTER).set_meta("pay_hint", true)
	pay.pressed.connect( func():
		if not buy_agreed:
			return
		command.emit("bondstore buy %d %s agree" % [tier_no, currency])
		buy_ask = []
		buy_agreed = false
		_rebuild())
	var back: = _plate(well, Rect2(WIDE - PAD - 96, bt, 96, bh))
	back.set_meta("buy_cancel", true)
	_label(back, "Cancel", Rect2(0, 0, 96, bh), Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	back.pressed.connect( func():
		buy_ask = []
		buy_agreed = false
		_rebuild())



const CURRENCIES: = ["usd", "gbp", "eur"]
const EURO_REGIONS: = ["AT", "BE", "CY", "DE", "EE", "ES", "FI", "FR", "GR", "HR", "IE", "IT", "LT", "LU", "LV", "MT", "NL", "PT", "SI", "SK"]
const STORE_CFG: = "user://store.cfg"
var currency: = ""
var store_cfg: = STORE_CFG


static func region_currency(locale: String) -> String:
	var region: = locale.get_slice("_", 1).to_upper() if "_" in locale else ""
	if region == "GB" or region == "UK":
		return "gbp"
	return "eur" if region in EURO_REGIONS else "usd"


func _load_currency() -> void :
	if currency != "":
		return
	var cf: = ConfigFile.new()
	var saved: = str(cf.get_value("store", "currency", "")) if cf.load(store_cfg) == OK else ""
	currency = saved if saved in CURRENCIES else region_currency(OS.get_locale())


func set_currency(c: String) -> void :
	if not c in CURRENCIES:
		return
	currency = c
	var cf: = ConfigFile.new()
	cf.load(store_cfg)
	cf.set_value("store", "currency", c)
	cf.save(store_cfg)
	_rebuild()



static func money(cur: String, n: int) -> String:
	return {"gbp": "£", "eur": "€"}.get(cur, "$") + str(n)



func _currency_picker(top: float) -> void :
	_load_currency()
	for i in CURRENCIES.size():
		var c: String = CURRENCIES[i]
		var b: = Button.new()
		b.position = Vector2(SIZE.x - EDGE - (3 - i) * 52 + 4, top + 2)
		b.size = Vector2(48, 32)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "Show the prices in %s" % {"usd": "US dollars", "gbp": "pounds", "eur": "euros"}[c]
		Polished.button(b, c == currency)
		b.set_meta("currency", c)
		_bar.add_child(b)
		_label(b, c.to_upper(), Rect2(0, 0, 48, 32), Polished.GOLD if c == currency else Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_CENTER)
		b.pressed.connect( func(): set_currency(c))



func on_checkout(msg: Dictionary) -> void :
	var url: = str(msg.get("url", ""))
	if url.begins_with("https://checkout.stripe.com/"):
		open_page.call(url)


static var _icons: = {}


func _item_icon(id: int) -> Texture2D:
	if not _icons.has(id):
		var img: = preload("res://asset_bundle.gd").image("res://assets/ui/items/%d.png" % id)
		_icons[id] = ImageTexture.create_from_image(img) if img != null else null
	return _icons[id]



func _wheel(ev: InputEvent) -> void :
	if scroll == null or not (ev is InputEventMouseButton) or not ev.pressed:
		return
	if ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		scroll.scroll_vertical += int(CELL.y * 3) * (-1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		scroll.accept_event()






func _build_perks() -> void :
	var foot: = BODY_Y + BODY_H - 20
	var bottom: = foot - 4
	var mine: = my_rank()
	var founder: = bool(data.get("founder", false))
	var id: = String(mine[0]) if not mine.is_empty() else ("founder" if founder else "")
	var rname: = String(mine[1]) if not mine.is_empty() else ("Founder" if founder else "")

	var left: = _well(Rect2(EDGE, BODY_Y, LEFT_W, bottom - BODY_Y))
	left.set_meta("my_rank", true)
	var lw: = LEFT_W
	const LP: = 8.0
	_label(left, "Your rank", Rect2(LP, 10, lw - LP * 2, 20), Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	if id == "":
		_big_label(left, "No rank yet", Rect2(LP, 60, lw - LP * 2, 36), WHITE)
	else:
		_badge(left, id, Vector2(roundf((lw - 13 * 6) / 2.0), 36), 6.0)
		var fx: = RankFx.name_rank(4, 4) if id == "founder" else RankFx.name_rank(int(mine[2]), int(mine[2]))
		_fx_text(left, Rect2(LP, 110, lw - LP * 2, 36), "", 0, rname, fx, Sup.colour(id), "b12", 2, true)
	if not mine.is_empty() and data.has("held_days"):
		Win.tile(left, "steelborder_divider_0", Rect2(LP + 4, 156, lw - LP * 2 - 8, 6), Rect2(0, 15, 36, 6))
		var days: = int(data.get("held_days", 0))
		_label(left, "Held for", Rect2(LP, 172, lw - LP * 2, 20), GREY, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		_big_label(left, "%d day%s" % [days, "" if days == 1 else "s"], Rect2(LP, 194, lw - LP * 2, 36), WHITE)
		_label(left, "Since %s" % str(data.get("since", "")), Rect2(LP, 234, lw - LP * 2, 20), GREY, "p12", HORIZONTAL_ALIGNMENT_CENTER)
	if staff_looks():
		_label(left, "Staff: all ranks unlocked", Rect2(LP, 266, lw - LP * 2, 20), GREEN, "p12", HORIZONTAL_ALIGNMENT_CENTER).set_meta("staff_note", true)

	var rx: = EDGE + LEFT_W + 10
	var rw: = SIZE.x - EDGE - rx
	var y: = BODY_Y
	var robe: = _plate(_page, Rect2(rx, y, rw, WARDROBE_H), true)
	robe.set_meta("wardrobe", true)
	var icon: = TextureRect.new()
	icon.texture = _item_icon(WARDROBE_ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(PAD, 4)
	icon.size = Vector2(36, 32)
	robe.add_child(icon)
	_label(robe, "Wardrobe", Rect2(PAD + 44, 3, 160, 20), Polished.GOLD, "b12")
	_label(robe, "Equip pets, cosmetics and social / chat FX & titles", Rect2(PAD + 44, 21, rw - PAD * 2 - 44, 16), WHITE, "p11")
	robe.pressed.connect( func():
		close()
		wardrobe_requested.emit())
	y += WARDROBE_H + GAP

	var well: = _well(Rect2(rx, y, rw, LOOKS_H))
	well.set_meta("rank_looks", true)
	_label(well, "Your rank's looks", Rect2(PANEL_PAD, 4, rw - PANEL_PAD * 2, 18), Polished.GOLD, "b12")
	var look_id: = id if id != "" else (String(ranks()[0][0]) if not ranks().is_empty() else "")
	var look_r: = _rank(look_id)
	var look_name: = rname if id != "" else (String(look_r[1]) if not look_r.is_empty() else "")
	var have: = id != "" or staff_looks()
	var vx: = PANEL_PAD + 96
	var sx: = rw - PANEL_PAD - 88
	var vw: = sx - 6 - vx
	for i in 3:
		var ly: = 24.0 + i * 20.0
		_label(well, ["Badge", "Title", "Name colour"][i], Rect2(PANEL_PAD, ly, 92, 20), WHITE)
	if look_id != "":
		_badge(well, look_id, Vector2(vx, 24 + 4.5))
		var tf: = RankFx.title_rank(look_name)
		_fx_text(well, Rect2(vx, 24 + 20, vw, 20), look_name, tf if have else 0, "", 0, Polished.GOLD if have else GREY)

	var from: = _rank(String(data.get("colour_from", "bonebound")))
	var natural: = not mine.is_empty() and not from.is_empty() and ranks().find(mine) >= ranks().find(from)
	var coloured: = natural or (staff_looks() and not from.is_empty())
	var named: = coloured or (have and id == "founder")
	var nc_rank: Array = mine if natural else from
	var tag: = "Founder" if (named and not coloured) else (String(nc_rank[1]) if not nc_rank.is_empty() else "")
	var nf: = 0
	if coloured:
		nf = RankFx.name_rank(int(nc_rank[2]), int(nc_rank[2]))
	elif named:
		nf = RankFx.name_rank(4, 4)
	var tag_w: = Win.UiFont.get_font("p11").get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var me: = str(main.player_name) if main != null and "player_name" in main and str(main.player_name) != "" else "You"
	var shown: = me
	while shown.length() > 2 and Win.UiFont.get_font("p12").get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + RankFx.PAD * 2 + 6 + tag_w > vw:
		shown = shown.trim_suffix("...").left(-1) + "..."
	var name_ctl: = _fx_text(well, Rect2(vx, 24 + 40, vw - tag_w - 6, 20), "", 0, shown, nf, Sup.colour(String(nc_rank[0])) if named and coloured else (Sup.colour("founder") if named else GREY))
	_label(well, tag, Rect2(vx + name_ctl.size.x + 6, 24 + 40, tag_w + 1, 20), GREY, "p11")
	for i in 3:
		var ok: = have if i < 2 else named
		_label(well, "In Wardrobe" if ok else "Locked", Rect2(sx, 24 + i * 20, 88, 20), GREEN if ok else GREY, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
	y += LOOKS_H + GAP


	var discord: = int(data.get("discord", 0))
	if discord > 0:
		var dlinked: = discord == 2
		var dlink: = _plate(_page, Rect2(rx, y, rw, LINK_H))
		dlink.set_meta("link_discord", discord)
		_discord_dress(dlink)
		var tx: = PAD + (DISCORD_MARK_W + 4.0 if _discord_mark() != null else 0.0)
		var tw: = rw - tx - PAD
		var who: = str(data.get("discord_name", ""))
		var dhead: = "Link Discord"
		if dlinked:
			dhead = "Press again to unlink" if unlink_armed else _fit_text("Discord linked: " + who if who != "" else "Discord linked", tw, "b12")
		dlink.tooltip_text = "Press twice to unlink your Discord account" if dlinked else "Opens Discord in your browser to link this account"
		_label(dlink, dhead, Rect2(tx, 1, tw, 18), (Polished.ORANGE if unlink_armed else Color.WHITE) if dlinked else Color.WHITE, "b12", HORIZONTAL_ALIGNMENT_CENTER)
		_label(dlink, "Your rank's role on our Discord" if dlinked else "Get your rank's role on our Discord", Rect2(tx, 17, tw, 15), DISCORD_SUB, "p11", HORIZONTAL_ALIGNMENT_CENTER)
		if dlinked:
			dlink.pressed.connect( func():
				if unlink_armed:
					unlink_armed = false
					command.emit("support unlink")
				else:
					unlink_armed = true
					_rebuild())
		else:
			dlink.pressed.connect( func(): command.emit("support link"))
		y += LINK_H + GAP


	var patreon: = int(data.get("patreon", 0))
	if patreon > 0:
		var linked: = patreon == 2
		var plink: = _plate(_page, Rect2(rx, y, rw, LINK_H))
		plink.set_meta("link_patreon", patreon)
		plink.tooltip_text = "Your Patreon is linked to this account" if linked else "Opens Patreon in your browser to link this account"
		_label(plink, "Patreon linked" if linked else "Link Patreon", Rect2(PAD, 1, rw - PAD * 2, 18), GREEN if linked else Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_CENTER)
		_label(plink, "Each month you pay counts toward your rank" if linked else "Founder and monthly support, automatically", Rect2(PAD, 17, rw - PAD * 2, 15), GREY, "p11", HORIZONTAL_ALIGNMENT_CENTER)
		if not linked:
			plink.pressed.connect( func(): command.emit("support patreon"))
		y += LINK_H + GAP

	var pid: = id if id != "" else look_id
	var card: = _well(Rect2(rx, y, rw, bottom - y))
	card.set_meta("rank_perks", pid)
	var head: = "This rank's perks" if id != "" else "First rank's perks"
	var hw: = Win.UiFont.get_font("b12").get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_label(card, head, Rect2(PANEL_PAD, 4, hw + 1, 20), Polished.GOLD, "b12")
	if pid != "":
		_badge(card, pid, Vector2(PANEL_PAD + hw + 10, 4 + 4.5))
		_label(card, rname if id != "" else look_name, Rect2(PANEL_PAD + hw + 29, 4, rw - PANEL_PAD * 2 - hw - 29, 20), Sup.colour(pid), "b12")
		var perks: = perks_of(pid)
		var room: = card.size.y - 2 - 26
		var whole: bool = _perk_rows(null, perks, Rect2(0, 0, rw - PANEL_PAD * 2, room))[0] == perks.size()
		var r: Array = _perk_rows(card, perks, Rect2(PANEL_PAD, 26, rw - PANEL_PAD * 2, room - (0.0 if whole else 20.0)))
		if not whole:
			_label(card, "+%d more on the Ranks tab" % (perks.size() - int(r[0])), Rect2(PANEL_PAD + 14, r[1], rw - PANEL_PAD * 2 - 14, 20), Polished.ORANGE)
	_label(_page, "Open the Wardrobe to equip your badge, title, name colour and teleport effect.", Rect2(EDGE, foot - 10 + 6, WIDE, 20), Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)



func _big_label(parent: Control, text: String, rect: Rect2, colour: Color) -> Label:
	var l: = _label(parent, text, rect, colour, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	l.label_settings.font = Win.UiFont.get_scaled("b12")
	l.label_settings.font_size = 32
	l.label_settings.shadow_offset = Vector2(2, 2)
	l.size = rect.size
	return l




func _fx_text(parent: Control, rect: Rect2, title: String, tag_rank: int, name: String, name_fx: int, colour: Color, font: = "p12", k: = 1, centre: = false) -> Control:
	var tex: Texture2D = RankFx.piece(null, null, title, tag_rank, name, name_fx, false, font) if tag_rank > 0 or name_fx > 0 else null
	if tex == null:
		var text: = ("[%s]" % title if title != "" else "") + (" " if title != "" and name != "" else "") + name
		if k > 1:
			return _big_label(parent, text, rect, colour)
		var w: = Win.UiFont.get_font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		return _label(parent, text, Rect2(rect.position.x + ((rect.size.x - w) / 2.0 if centre else 0.0), rect.position.y, minf(w + 1, rect.size.x), rect.size.y), colour, font)
	var iw: = tex.get_width() * k
	var ih: = tex.get_height() / 2 * k
	var line: = RichTextLabel.new()
	line.bbcode_enabled = true
	line.scroll_active = false
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.clip_contents = true
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.material = RankFx.material()
	line.set_meta("fx_text", name if name != "" else title)
	line.add_image(tex, iw, ih)
	line.position = Vector2(rect.position.x + (roundf((rect.size.x - iw) / 2.0) if centre else 0.0), rect.position.y + roundf((rect.size.y - ih) / 2.0) - 1)
	line.size = Vector2(iw, ih + 2)
	parent.add_child(line)
	return line



func _build_bar() -> void :
	var mine: = my_rank()
	var top: = FOOT_Y + 10
	_label(_bar, "Your rank", Rect2(EDGE, top, RANK_COL, 16), Polished.ORANGE)
	if mine.is_empty():
		var founder: = bool(data.get("founder", false))
		if founder:
			_badge(_bar, "founder", Vector2(EDGE, top + 22))
		_label(_bar, "Founder" if founder else "None yet", Rect2(EDGE + (19 if founder else 0), top + 18, RANK_COL - 19, 20), Sup.colour("founder") if founder else WHITE, "b12")
	else:
		_badge(_bar, String(mine[0]), Vector2(EDGE, top + 22))
		_label(_bar, String(mine[1]), Rect2(EDGE + 19, top + 18, RANK_COL - 19, 20), Sup.colour(String(mine[0])), "b12")

	var bx: = EDGE + RANK_COL + BAR_GAP
	var bw: = TRACK_W
	var store_tab: = tab == STORE_TAB
	var mid_end: = (SIZE.x - EDGE - 3 * 52 + 4 if store_tab else SIZE.x - EDGE - 112) - BAR_GAP
	_label(_bar, "%s supported" % _dollars(total()), Rect2(bx, top, mid_end - bx, 16), WHITE)
	var next: = _next_rank()
	var next_text: = "Top rank reached" if next.is_empty() else "%s to %s" % [_dollars(int(next[3]) - total()), String(next[1])]
	if store_tab:
		_label(_bar, next_text, Rect2(bx, top + 18, mid_end - bx, 18), Polished.GOLD)
		_currency_picker(top)
		return
	var track: = Panel.new()
	track.position = Vector2(bx, top + 24)
	track.size = Vector2(bw, 8)
	track.add_theme_stylebox_override("panel", Polished.box(false, true))
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(track)
	var lo: = int(mine[3]) if not mine.is_empty() else 0
	var frac: = 1.0 if next.is_empty() else clampf(float(total() - lo) / float(maxi(1, int(next[3]) - lo)), 0.0, 1.0)
	var fill: = ColorRect.new()
	fill.color = Color8(0, 190, 0)
	fill.position = Vector2(bx + 2, top + 26)
	fill.size = Vector2((bw - 4) * frac, 4)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(fill)
	_label(_bar, next_text, Rect2(bx + bw + BAR_GAP, top + 19, mid_end - (bx + bw + BAR_GAP), 18), Polished.GOLD)
	var b: = _plate(_bar, Rect2(SIZE.x - EDGE - 112, top, 112, FOOT_H - 20), true)
	b.set_meta("support_button", true)
	_note = _label(b, "Support", Rect2(0, 0, 112, FOOT_H - 20), Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	b.pressed.connect(_support_pressed)



var open_page: = func(url: String): OS.shell_open(url)


func _support_pressed() -> void :
	if SUPPORT_URL != "":
		open_page.call(SUPPORT_URL)
	else:
		_show_tab(STORE_TAB)


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

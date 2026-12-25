extends Control









signal closed

const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const RankFx: = preload("res://rank_fx.gd")
const Chat: = preload("res://chat.gd")
const Skills: = preload("res://skills_ui.gd")
const Art: = preload("res://hiscore_art.gd")
const Groups: = preload("res://groups_settings.gd")
const GroupsUi: = preload("res://groups_ui.gd")
const Achievements: = preload("res://achievements_ui.gd")
const SIZE: = Vector2(664, 404)
const EDGE: = 16.0
const FOOT_H: = 28.0
const FOOT_Y: = SIZE.y - 8 - FOOT_H
const TOP: = 42.0
const LEFT_W: = 214.0
const RIGHT_X: = EDGE + LEFT_W + 8.0
const RIGHT_W: = SIZE.x - EDGE - RIGHT_X
const TILE_H: = 46.0
const TILE_GAP: = 6.0
const TAB_Y: = TOP + TILE_H * 2 + TILE_GAP + 8.0
const TAB_H: = 24.0
const TAB_GAP: = 5.0
const BODY_Y: = TAB_Y + TAB_H + 6.0
const BODY_H: = FOOT_Y - 6.0 - BODY_Y
const WIDE: = SIZE.x - EDGE * 2
const HINT_H: = 18.0
const CELL: = Vector2(0, 28)
const TABS: = [["skills", "Skills", "side_icons_1"], ["bosses", "Bosses", "side_icons_61"], ["activities", "Activities", "side_icons_37"], ["pvp", "PvP", "side_icons_59"]]
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color(1, 1, 0)
const MUTED: = Color("a8a391")
const GREEN: = Color("4cc34c")
const PAD: = 8.0
const FIXED_RANKS: = {100: "Clan admin", 125: "Clan deputy", 126: "Clan owner"}
const MEDALS: = ["Bronze", "Iron", "Steel", "Mithril", "Adamant", "Rune", "Dragon"]
const PVP: = ["Player kills", "Best kill streak", "Duels won", "Free for all kills", "Free for all wins", "Wilderness kills"]
const TIERS: = ["beginner", "easy", "medium", "hard", "elite", "master"]

var main
var data: = {}
var tab: = "skills"
var labels: Array = []
var scroll: ScrollContainer
var grid: Control
var friend_button: Button
var _wanted: = ""
var _tabs: Array[Button] = []
var _body: Control
var _hint: Label
var _hint_text: = ""
var _foot: Control


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 90
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(self, SIZE, "Player card", close, FOOT_Y)
	_build_tabs()
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_body)
	_foot = Control.new()
	_foot.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_foot)


func is_open() -> bool:
	return visible


func close() -> void :
	if visible:
		visible = false
		_wanted = ""
		closed.emit()



func lookup(who: String) -> void :
	who = who.strip_edges()
	if who == "" or main == null or main.net == null:
		return
	_wanted = who.to_lower()
	main.net.send_line("hiscore " + who)



func on_hiscore(msg: Dictionary) -> void :
	if _wanted == "" and not visible:
		return
	if _wanted != "" and String(msg.get("name", "")).to_lower() != _wanted and not visible:
		return
	data = msg
	_wanted = ""
	if not visible:
		tab = "skills"
		place(get_viewport_rect().size)
		visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_free_mouse.call_deferred()
	_rebuild()


func _free_mouse() -> void :
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE



func place(vp: Vector2) -> void :
	var f: = preload("res://window_fit.gd").fit(SIZE, vp)
	var s: float = f["scale"]
	var room: = (vp.y - 48.0) / SIZE.y
	if s > room:
		s = room
	scale = Vector2(s, s)
	var pos: Vector2 = f["pos"]
	pos.y = clampf((vp.y - SIZE.y * s) * 0.5, 24.0, maxf(24.0, vp.y - SIZE.y * s - 24.0))
	pos.x = clampf(pos.x, 0.0, maxf(0.0, vp.x - SIZE.x * s))
	position = pos.round()


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()




func _label(parent: Control, text: String, rect: Rect2, colour: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: = Win.label(text, rect, colour, font)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	l.size = rect.size
	l.set_meta("box", rect.size)
	parent.add_child(l)
	labels.append(l)
	return l




static func text_w(text: String, font: = "p12") -> float:
	return ceilf(Win.UiFont.get_font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 1.06) + 1.0


func _well(parent: Control, rect: Rect2, selected: = false) -> Panel:
	var back: = ColorRect.new()
	back.color = Color(0.055, 0.047, 0.035, 0.9)
	back.set_meta("glass_skip", true)
	back.position = rect.position + Vector2(1, 1)
	back.size = rect.size - Vector2(2, 2)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(back)
	var p: = Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", Polished.box(selected, true))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _button(parent: Control, text: String, rect: Rect2, on: Callable) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	Polished.button(b)
	b.pressed.connect(on)
	parent.add_child(b)
	return b


static func commas(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out



static func xp_text(xp: int) -> String:
	if xp >= 1000000000:
		return "%.2fB" % (xp / 1000000000.0)
	if xp >= 10000000:
		return "%.1fM" % (xp / 1000000.0)
	return commas(xp)


func _tip(c: Control, text: String) -> void :
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.mouse_entered.connect( func(): _set_hint(text))
	c.mouse_exited.connect( func(): _set_hint(_hint_text))


func _set_hint(text: String) -> void :
	if _hint != null:
		_hint.text = text




func _build_tabs() -> void :
	var font: Font = Win.UiFont.get_font("b12")
	var w: = floorf((WIDE - TAB_GAP * (TABS.size() - 1)) / TABS.size())
	for i in TABS.size():
		var b: = Button.new()
		b.position = Vector2(EDGE + i * (w + TAB_GAP), TAB_Y)
		b.size = Vector2(w, TAB_H)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect( func(): _show_tab(String(TABS[i][0])))
		add_child(b)
		Polished.button(b)
		var need: = 17.0 + 4.0 + font.get_string_size(String(TABS[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		b.set_meta("needs", need)
		var start: = floorf((w - need) * 0.5)
		Art.icon(b, Win.sprite(String(TABS[i][2])), Rect2(start, (TAB_H - 18.0) * 0.5, 17, 18))
		var l: = Win.label(String(TABS[i][1]), Rect2(start + 21, 0, need - 21 + 1, TAB_H), Polished.ORANGE, "b12")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_child(l)
		_tabs.append(b)


func _show_tab(which: String) -> void :
	tab = which
	_rebuild()


func _build_foot() -> void :
	var y: = FOOT_Y + 2
	var who: = String(data.get("name", ""))
	var mine: bool = main != null and String(main.get("player_name")).to_lower() == who.to_lower()
	friend_button = _button(_foot, "Add friend", Rect2(EDGE, y, 110, FOOT_H - 4), func():
		if main != null and main.net != null:
			main.net.send_line("friend add " + who))
	friend_button.visible = bool(data.get("found", false)) and not mine and who != ""
	_button(_foot, "Close", Rect2(SIZE.x - EDGE - 90, y, 90, FOOT_H - 4), close)




func _rebuild() -> void :
	labels.clear()
	for holder in [_body, _foot]:
		for c in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
	scroll = null
	grid = null
	_hint = null
	for i in _tabs.size():
		var on: bool = String(TABS[i][0]) == tab
		Polished.button(_tabs[i], on)
		for c in _tabs[i].get_children():
			if c is Label:
				(c as Label).label_settings.font_color = Polished.GOLD if on else Polished.ORANGE
	var found: = bool(data.get("found", false))
	_build_name(found)
	if found:
		_build_clan()
		_build_tiles()
		_build_hint()
		match tab:
			"skills":
				_build_skills()
			"bosses":
				_build_list(_boss_rows(), "No boss kills yet.")
			"activities":
				_build_list(_activity_rows(), "")
			"pvp":
				_build_list(_pvp_rows(), "")
	else:
		_label(_body, "No hiscores for this player yet.", Rect2(EDGE, TOP + TILE_H + TILE_GAP + 8, WIDE, 20), MUTED)
	for t in _tabs:
		t.visible = found
	_build_foot()



func _plate(rect: Rect2) -> Control:
	_well(_body, rect)
	var holder: = Control.new()
	holder.position = rect.position
	holder.size = rect.size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(holder)
	return holder




func _build_name(found: bool) -> void :
	var who: = String(data.get("name", ""))
	var rect: = Rect2(EDGE, TOP, LEFT_W if found else WIDE, TILE_H)
	var holder: = _plate(rect)
	var rank: = int(data.get("nrank", 0))
	var nc: = int(data.get("nc", 0))
	var nf: int = RankFx.name_rank(rank, nc)
	var badge: Texture2D = Chat.rank_texture(rank)
	var fx: Texture2D = RankFx.piece(badge, null, "", 0, who, nf, false) if nf > 0 else null
	var title: = String(Array(data.get("ach", [0, "", ""]))[2]) if found else ""
	var line_h: = 17.0
	var name_y: = floorf((TILE_H - line_h) * 0.5)
	var tfx: Texture2D = RankFx.piece(null, null, title, RankFx.title_rank(title), "", 0, false) if title != "" and RankFx.title_rank(title) > 0 else null
	if tfx != null and tfx.get_width() - RankFx.PAD * 2 <= rect.size.x - PAD * 2:
		var one: = Vector2(tfx.get_width(), tfx.get_height() * 0.5)
		var tt: = Art.icon(holder, tfx, Rect2(PAD - RankFx.PAD, 5 + floorf((line_h - one.y) * 0.5), one.x, one.y))
		tt.material = RankFx.material()
		tt.stretch_mode = TextureRect.STRETCH_SCALE
		tt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		name_y = TILE_H - 5.0 - line_h
	elif title != "":
		var tw: = minf(text_w("[%s]" % title), rect.size.x - PAD * 2)
		var tl: = _label(holder, "[%s]" % title, Rect2(PAD, 5, tw, line_h), Polished.GOLD)
		tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tl.set_meta("may_trim", true)
		name_y = TILE_H - 5.0 - line_h
	var x: = PAD
	if fx != null:
		var one: = Vector2(fx.get_width(), fx.get_height() * 0.5)
		var t: = Art.icon(holder, fx, Rect2(x - RankFx.PAD, name_y + floorf((line_h - one.y) * 0.5), one.x, one.y))
		t.material = RankFx.material()
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.set_meta("room", rect.size.x - PAD * 2 + RankFx.PAD)
	else:
		if badge != null:
			var b: = Art.icon(holder, badge, Rect2(x, name_y + floorf((line_h - badge.get_height()) * 0.5), badge.get_width(), badge.get_height()))
			b.stretch_mode = TextureRect.STRETCH_SCALE
			b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			x += badge.get_width() + 3.0
		_label(holder, who, Rect2(x, name_y, minf(text_w(who), rect.size.x - x - PAD), line_h), YELLOW)




func _build_clan() -> void :
	var rect: = Rect2(EDGE, TOP + TILE_H + TILE_GAP, LEFT_W, TILE_H)
	var holder: = _plate(rect)
	var clan: = String(data.get("clan", ""))
	var online: = bool(data.get("online", false))
	var tx: = PAD
	if clan != "":
		var motif: Array = data.get("clan_motif", [-1, -1, 0, 0])
		var tex: Texture2D = null
		var tint: = Color.WHITE
		if motif.size() > 2 and int(motif[0]) >= 0:
			var img: = preload("res://asset_bundle.gd").image("res://assets/tex/%d.png" % int(motif[0]))
			tex = ImageTexture.create_from_image(img) if img != null else null
			tint = Groups.TINTS[clampi(int(motif[2]), 0, Groups.TINTS.size() - 1)]
		if tex == null:
			var cloak: = int(GroupsUi.CLOAKS[clampi(maxi(int(data.get("clan_colour", 0)), 0), 0, GroupsUi.CLOAKS.size() - 1)])
			var img2: = preload("res://asset_bundle.gd").image("res://assets/ui/items/%d.png" % cloak)
			tex = ImageTexture.create_from_image(img2) if img2 != null else null
		if tex != null:
			var p: = Art.icon(holder, tex, Rect2(PAD, (TILE_H - 34.0) * 0.5, 34, 34))
			p.modulate = tint
		tx = PAD + 34.0 + PAD
	var w: = rect.size.x - tx - PAD
	var status: = "Online" if online else "Offline"
	var status_w: = text_w(status)
	var status_col: = GREEN if online else MUTED
	if clan != "":
		var cl: = _label(holder, clan, Rect2(tx, 5, w, 17), Polished.GOLD, "b12")
		cl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cl.set_meta("may_trim", true)
		var rank_text: = String(FIXED_RANKS.get(int(data.get("clan_rank", 0)), "Clan member"))
		_label(holder, rank_text, Rect2(tx, TILE_H - 5 - 17, text_w(rank_text), 17), Polished.ORANGE)
		_status(holder, Vector2(rect.size.x - PAD - status_w, TILE_H - 5 - 17), status, status_w, status_col)
	else:
		_label(holder, "Not in a clan", Rect2(tx, 5, w, 17), MUTED)
		_status(holder, Vector2(tx + 12, TILE_H - 5 - 17), status, status_w, status_col)



func _status(holder: Control, at: Vector2, status: String, status_w: float, colour: Color) -> void :
	var dot: = ColorRect.new()
	dot.color = GREEN if colour == GREEN else Color("6b665a")
	dot.position = Vector2(at.x - 12.0, at.y + 5.0)
	dot.size = Vector2(7, 7)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(dot)
	_label(holder, status, Rect2(at, Vector2(status_w, 17)), colour)




func _build_tiles() -> void :
	var lv: Array = data.get("lv", [])
	var total: Array = data.get("total", [0, 0, -1])
	var ach: Array = data.get("ach", [0, "Bronze", ""])
	var bosses: = 0
	for b in data.get("bosses", []):
		bosses += int(b[1])
	var pvp: Array = data.get("pvp", [0])
	var medal: = maxi(MEDALS.find(String(ach[1])), 0)
	var combat: = _combat(lv)
	var tiles: = [
		[Art.skill("attack"), "Combat", str(combat), ""], 
		[Art.skill("total_level"), "Total level", commas(int(total[0])), ("#" + commas(int(total[2]))) if int(total[2]) > 0 else ""], 
		[Art.skill("total_level"), "Total XP", xp_text(int(total[1])), ""], 
		[_helm(Achievements.RANK_HELMS[medal]), "Achievements", commas(int(ach[0])), String(ach[1])], 
		[Art.sprite("side_icons_61"), "Boss kills", commas(bosses), ""], 
		[Art.sprite("side_icons_59"), "Player kills", commas(int(pvp[0])), ""], 
	]
	var w: = floorf((RIGHT_W - TILE_GAP * 2) / 3.0)
	var tx: = PAD + 24.0 + 4.0
	var room: = w - tx - PAD
	for i in tiles.size():
		var t: Array = tiles[i]
		var holder: = _plate(Rect2(RIGHT_X + (i % 3) * (w + TILE_GAP), TOP + (i / 3) * (TILE_H + TILE_GAP), w, TILE_H))
		if t[0] != null:
			Art.icon(holder, t[0], Rect2(PAD, (TILE_H - 24.0) * 0.5, 24, 24))
		_label(holder, String(t[1]), Rect2(tx, 5, room, 17), MUTED)
		var value: = String(t[2])
		var note: = String(t[3])
		var value_w: = text_w(value)
		var note_w: = text_w(note) if note != "" else 0.0
		if note != "" and value_w + 6.0 + note_w > room:
			note = ""
			note_w = 0.0
		_label(holder, value, Rect2(tx, TILE_H - 5 - 17, minf(value_w, room), 17), YELLOW)
		if note != "":
			_label(holder, note, Rect2(w - PAD - note_w, TILE_H - 5 - 17, note_w, 17), MUTED, "p12", HORIZONTAL_ALIGNMENT_RIGHT)


func _helm(item: int) -> Texture2D:
	var img: = preload("res://asset_bundle.gd").image("res://assets/ui/items/%d.png" % item)
	return ImageTexture.create_from_image(img) if img != null else null



static func _combat(b: Array) -> int:
	if b.size() < 7:
		return 3
	var base: float = 0.25 * (float(b[1]) + float(b[3]) + floorf(float(b[5]) / 2.0))
	var melee: float = 0.325 * (float(b[0]) + float(b[2]))
	var ranged: float = 0.325 * floorf(float(b[4]) * 1.5)
	var magic: float = 0.325 * floorf(float(b[6]) * 1.5)
	return int(floorf(base + maxf(melee, maxf(ranged, magic))))



func _build_hint() -> void :
	_hint_text = "Hover a skill for its rank and XP" if tab == "skills" else ""
	_hint = _label(_body, _hint_text, Rect2(EDGE + 2, BODY_Y + BODY_H - HINT_H, WIDE - 4, HINT_H), MUTED)


func _build_skills() -> void :
	var lv: Array = data.get("lv", [])
	var xp: Array = data.get("xp", [])
	var rank: Array = data.get("rank", [])
	var gap: = 2.0
	var cw: = floorf((WIDE - gap * 5) / 6.0)
	var ch: = 40.0
	var n: = 0
	for s in Skills.LAYOUT:
		if s < 0:
			continue
		var level: = int(lv[s]) if s < lv.size() else 1
		var x: = int(xp[s]) if s < xp.size() else 0
		if level >= 99:
			while level < 126 and x >= Skills.xp_for_level(level + 1):
				level += 1
		var r: = int(rank[s]) if s < rank.size() else -1
		var rect: = Rect2(EDGE + (n % 6) * (cw + gap), BODY_Y + (n / 6) * (ch + gap), cw, ch)
		_well(_body, rect)
		var holder: = Control.new()
		holder.position = rect.position
		holder.size = rect.size
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.add_child(holder)
		var pic: = Art.skill(String(Skills.FILE_NAMES[s]))
		if pic != null:
			Art.icon(holder, pic, Rect2(8, 8, 24, 24))
		_label(holder, str(level), Rect2(36, 0, cw - 40, ch), YELLOW, "b12", HORIZONTAL_ALIGNMENT_RIGHT)
		var hover: = Control.new()
		hover.position = rect.position
		hover.size = rect.size
		_body.add_child(hover)
		_tip(hover, "%s: level %d, rank %s, %s XP" % [Skills.SKILL_NAMES[s], level, commas(r) if r > 0 else "unranked", commas(x)])
		n += 1



func _boss_rows() -> Array:
	var rows: = []
	for b in data.get("bosses", []):
		var rank: = int(b[2])
		rows.append([Art.boss(String(b[3]) if b.size() > 3 else "", String(b[0]), 40), String(b[0]), commas(int(b[1])), 
			"%s: %s kills, rank %s" % [b[0], commas(int(b[1])), commas(rank) if rank > 0 else "unranked"]])
	return rows


func _activity_rows() -> Array:
	var rows: = []
	var clues: = {}
	for c in data.get("clues", []):
		clues[String(c[0])] = int(c[1])
	for t in TIERS:
		rows.append([null, "Clue scrolls (%s)" % t, commas(int(clues.get(t, 0))), ""])
	var lms: Array = data.get("lms", [0, -1])
	var sw: Array = data.get("sw", [0, -1])
	rows.append([null, "Last Man Standing", commas(int(lms[0])), "Last Man Standing: rank %s" % (commas(int(lms[1])) if int(lms[1]) > 0 else "unranked")])
	rows.append([null, "Soul Wars Zeal", commas(int(sw[0])), "Soul Wars Zeal: rank %s" % (commas(int(sw[1])) if int(sw[1]) > 0 else "unranked")])
	return rows


func _pvp_rows() -> Array:
	var rows: = []
	var pvp: Array = data.get("pvp", [])
	for i in PVP.size():
		rows.append([null, PVP[i], commas(int(pvp[i])) if i < pvp.size() else "0", ""])
	return rows



func _build_list(rows: Array, empty: String) -> void :
	var box: = Rect2(EDGE, BODY_Y, WIDE, BODY_H - HINT_H - 2)
	_well(_body, box)
	if rows.is_empty():
		_label(_body, empty, Rect2(box.position.x + 10, box.position.y + 4, box.size.x - 20, 20), MUTED)
		return
	var lines: = ceili(rows.size() / 2.0)
	var tall: = lines * CELL.y > box.size.y - 6
	scroll = ScrollContainer.new()
	scroll.position = box.position + Vector2(3, 3)
	scroll.size = box.size - Vector2(6 + (14 if tall else 0), 6)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_body.add_child(scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(grid)
	scroll.gui_input.connect(_wheel)
	if tall:
		var bar = preload("res://bank_ui.gd").Bar.new()
		bar.ui = self
		bar.position = Vector2(box.end.x - 17, box.position.y + 2)
		bar.size = Vector2(16, box.size.y - 4)
		_body.add_child(bar)
	var colw: = floorf(scroll.size.x / 2.0)
	for i in rows.size():
		var r: Array = rows[i]
		var row: = Control.new()
		row.position = Vector2((i % 2) * colw, (i / 2) * CELL.y)
		row.size = Vector2(colw, CELL.y)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(row)
		var tx: = 6.0
		if r[0] != null:
			Art.icon(row, r[0], Rect2(4, 2, 24, 24))
			tx = 34.0
		var val_w: = 70.0
		var name: = _label(row, String(r[1]), Rect2(tx, 0, colw - tx - val_w - 8, CELL.y), Polished.ORANGE)
		name.clip_text = true
		name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name.set_meta("may_trim", true)
		_label(row, String(r[2]), Rect2(colw - val_w - 6, 0, val_w, CELL.y), WHITE if String(r[2]) != "0" else MUTED, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
		if String(r[3]) != "":
			_tip(row, String(r[3]))
		else:
			_tip(row, String(r[1]))
	grid.custom_minimum_size = Vector2(scroll.size.x, lines * CELL.y)
	grid.size = Vector2(scroll.size.x, maxf(lines * CELL.y, scroll.size.y))


func _wheel(ev: InputEvent) -> void :
	if scroll == null or not (ev is InputEventMouseButton) or not ev.pressed:
		return
	if ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		scroll.scroll_vertical += int(CELL.y) * (-1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		scroll.accept_event()
